//Adam Montgomery 11/28/2026
//This file was created with the help of Claude code!
// Edited by Elijah 2026-12-08: currentPost / isCurrentPlaying for the mini player

import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:tether_social/models/Post.dart';
import 'package:tether_social/models/PostBatch.dart';
import 'package:tether_social/services/DemoAudioService.dart';

/// Where the loaded track is, for the scrub bar.
@immutable
class PlaybackProgress {
  final Duration position;

  /// Null until the player reports the track's length.
  final Duration? duration;

  const PlaybackProgress({this.position = Duration.zero, this.duration});

  static const PlaybackProgress zero = PlaybackProgress();

  PlaybackProgress copyWith({Duration? position, Duration? duration}) =>
      PlaybackProgress(position: position ?? this.position, duration: duration ?? this.duration);
}

/// Owns the feed's posts and loads them page by page for DiscoverPostsView.
class ViewPostsViewModel extends ChangeNotifier {
  final DemoAudioService _service;
  final int batchSize;

  /// [playerFactory] lets tests supply a fake AudioPlayer.
  ViewPostsViewModel(
    this._service, {
    this.batchSize = 10,
    AudioPlayer Function()? playerFactory,
  }) : _playerFactory = playerFactory ?? AudioPlayer.new;

  /// A page can come back empty but with more to fetch if every post on it
  /// failed to download. Keep trying up to this many pages per load.
  static const int _maxPagesPerLoad = 3;

  final List<Post> _posts = [];
  String? _cursor;
  bool _hasMore = true;
  bool _isLoading = false;
  String? _errorMessage;

  /// Posts loaded so far, in feed order. Read-only for the view.
  List<Post> get posts => List.unmodifiable(_posts);

  /// True while a batch is being downloaded.
  bool get isLoading => _isLoading;

  /// False once the end of the feed has been reached.
  bool get hasMore => _hasMore;

  String? get errorMessage => _errorMessage;

  Future<void> loadMorePosts() async {
    if (_isLoading || !_hasMore) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      for (var page = 0; page < _maxPagesPerLoad && _hasMore; page++) {
        final PostBatch batch = await _service.downloadBatch(
          startAfterPostId: _cursor,
          batchSize: batchSize,
        );
        _posts.addAll(batch.posts);
        _cursor = batch.nextCursor ?? _cursor;
        _hasMore = batch.hasMore;
        if (batch.posts.isNotEmpty) break;
      }
    } catch (e) {
      _errorMessage = "Couldn't load posts. Check your connection and try again.";
      debugPrint('ViewPostsViewModel load error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Clears the feed and loads it again from the first page (pull to refresh).
  Future<void> refresh() async {
    if (_isLoading) return;
    await _stopPlayback();
    _posts.clear();
    _cursor = null;
    _hasMore = true;
    await loadMorePosts();
  }

  // ---------------------------------------------------------------------------
  // Audio playback. Audio is downloaded only when a post is first played.
  // ---------------------------------------------------------------------------

  /// How many decrypted tracks to keep in memory so replaying them is instant.
  static const int _maxCachedTracks = 5;

  final AudioPlayer Function() _playerFactory;
  AudioPlayer? _player;
  StreamSubscription<void>? _playerCompleteSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;

  /// Position and length of the track loaded in the player.
  ///
  /// Kept out of notifyListeners() on purpose: the player reports position
  /// several times a second, and only the active scrub bar needs those
  /// updates, not the whole feed. Listen with a ValueListenableBuilder.
  final ValueNotifier<PlaybackProgress> progress = ValueNotifier(PlaybackProgress.zero);

  String? _currentPostId; // post loaded into the player (playing or paused)
  bool _isPlaying = false;
  String? _audioLoadingPostId; // post whose audio is downloading right now
  String? _audioErrorPostId; // post whose audio failed to load or play
  final Map<String, Uint8List> _audioCache = {}; // insertion-ordered: oldest first

  bool isPlaying(Post post) => _isPlaying && _currentPostId == post.postId;
  bool isAudioLoading(Post post) => _audioLoadingPostId == post.postId;
  bool hasAudioError(Post post) => _audioErrorPostId == post.postId;

  /// True if [post] is loaded in the player (playing or paused), so its
  /// scrub bar is live and can seek.
  bool isActive(Post post) => _currentPostId == post.postId;

  /// The post loaded in the player (playing or paused), or null. Used by the
  /// mini player and the full player sheet.
  Post? get currentPost {
    for (final p in _posts) {
      if (p.postId == _currentPostId) return p;
    }
    return null;
  }

  /// True while the current post is playing (false when paused).
  bool get isCurrentPlaying => _isPlaying && _currentPostId != null;

  /// Jumps the active track to [position]. Ignored for any other post.
  Future<void> seek(Post post, Duration position) async {
    if (_currentPostId != post.postId || _player == null) return;
    final Duration? length = progress.value.duration;
    if (position < Duration.zero) position = Duration.zero;
    if (length != null && position > length) position = length;
    _setProgress(progress.value.copyWith(position: position)); // move the thumb immediately
    await _player!.seek(position);
  }

  /// Play button handler: plays, pauses or resumes [post].
  ///
  /// The first play downloads and decrypts the audio. Tapping a different
  /// post stops the current one; tapping a post while it downloads cancels it.
  Future<void> togglePlayback(Post post) async {
    final String id = post.postId;
    final AudioPlayer player = _ensurePlayer();

    // Tapped while its audio is still downloading: cancel.
    if (_audioLoadingPostId == id) {
      _audioLoadingPostId = null;
      notifyListeners();
      return;
    }

    // Same post as the player has loaded: pause or resume.
    if (_currentPostId == id) {
      _isPlaying = !_isPlaying;
      notifyListeners();
      await (_isPlaying ? player.resume() : player.pause());
      return;
    }

    // A different post: stop whatever is playing, then load and play this one.
    await _stopPlayback();
    _audioErrorPostId = null;
    _audioLoadingPostId = id;
    notifyListeners();

    try {
      final Uint8List audio = _audioCache[id] ?? await _service.downloadAudio(post);
      // The user tapped another post (or this one again) while downloading.
      if (_audioLoadingPostId != id) return;

      _cacheAudio(id, audio);
      _audioLoadingPostId = null;
      _currentPostId = id;
      _isPlaying = true;
      _setProgress(PlaybackProgress.zero);
      notifyListeners();
      // Tell the player the real format (wav, flac, ...) so every platform can
      // decode it. Older posts without a mimeType fall back to mp3.
      final String mimeType = post.mimeType.isEmpty ? 'audio/mpeg' : post.mimeType;
      await player.play(BytesSource(audio, mimeType: mimeType));
    } catch (e) {
      debugPrint('ViewPostsViewModel playback error for $id: $e');
      // Only show the error if this post is still the one the user wants.
      if (_audioLoadingPostId == id || _currentPostId == id) {
        _audioLoadingPostId = null;
        _currentPostId = null;
        _isPlaying = false;
        _audioErrorPostId = id;
        notifyListeners();
      }
    }
  }

  AudioPlayer _ensurePlayer() {
    if (_player == null) {
      _player = _playerFactory();
      // When a track finishes, reset so the next tap plays it from the start.
      _playerCompleteSub = _player!.onPlayerComplete.listen((_) {
        _currentPostId = null;
        _isPlaying = false;
        _setProgress(PlaybackProgress.zero);
        notifyListeners();
      });
      _positionSub = _player!.onPositionChanged.listen((position) {
        if (_currentPostId != null) {
          _setProgress(progress.value.copyWith(position: position));
        }
      });
      _durationSub = _player!.onDurationChanged.listen((duration) {
        if (_currentPostId != null && duration > Duration.zero) {
          _setProgress(progress.value.copyWith(duration: duration));
        }
      });
    }
    return _player!;
  }

  Future<void> _stopPlayback() async {
    if (_currentPostId == null && _audioLoadingPostId == null) return;
    _currentPostId = null;
    _isPlaying = false;
    _audioLoadingPostId = null;
    _setProgress(PlaybackProgress.zero);
    await _player?.stop();
  }

  void _cacheAudio(String postId, Uint8List audio) {
    _audioCache.remove(postId); // re-insert to mark as most recently used
    _audioCache[postId] = audio;
    if (_audioCache.length > _maxCachedTracks) {
      _audioCache.remove(_audioCache.keys.first);
    }
  }

  bool _isDisposed = false;

  /// Updates [progress] unless disposed (downloads can finish after dispose).
  void _setProgress(PlaybackProgress value) {
    if (!_isDisposed) progress.value = value;
  }

  /// Downloads can finish after the view model is disposed; ignore their
  /// updates instead of crashing.
  @override
  void notifyListeners() {
    if (!_isDisposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _playerCompleteSub?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _player?.dispose();
    progress.dispose();
    super.dispose();
  }
}
