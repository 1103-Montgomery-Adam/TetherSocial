//Adam Montgomery 11/28/2026
//This file was created with the help of Claude code!
import 'dart:async';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tether_social/models/Post.dart';
import 'package:tether_social/models/PostBatch.dart';
import 'package:tether_social/services/DemoAudioService.dart';
import 'package:tether_social/viewmodels/ViewPostsViewModel.dart';

//to run test:
//flutter test test/view_posts_view_model_test.dart

/// Serves pre-scripted pages instead of talking to Firebase.
/// `Fake` (from flutter_test) means only downloadBatch needs implementing.
class FakeAudioService extends Fake implements DemoAudioService {
  final List<PostBatch> pages;
  final List<String?> cursorsRequested = [];
  int calls = 0;
  bool shouldThrow = false;
  Completer<void>? gate; // when set, downloadBatch waits on it

  FakeAudioService(this.pages);

  @override
  Future<PostBatch> downloadBatch({String? startAfterPostId, int batchSize = 10}) async {
    cursorsRequested.add(startAfterPostId);
    if (gate != null) await gate!.future;
    if (shouldThrow) throw Exception('network down');
    return pages[calls++];
  }

  // --- audio ---
  final List<String> audioRequests = [];
  final Set<String> brokenAudio = {};
  final Map<String, Completer<void>> audioGates = {};

  @override
  Future<Uint8List> downloadAudio(Post post) async {
    audioRequests.add(post.postId);
    await audioGates[post.postId]?.future;
    if (brokenAudio.contains(post.postId)) throw StateError('audio missing');
    return Uint8List.fromList(post.postId.codeUnits);
  }
}

/// Records what the view model asks the player to do; plays no sound.
class FakePlayer extends Fake implements AudioPlayer {
  final List<String> log = [];
  final List<String?> mimeTypes = []; // mimeType passed to each play()
  final StreamController<void> completeController = StreamController<void>.broadcast();

  @override
  Stream<void> get onPlayerComplete => completeController.stream;

  final StreamController<Duration> positionController = StreamController<Duration>.broadcast();
  final StreamController<Duration> durationController = StreamController<Duration>.broadcast();

  @override
  Stream<Duration> get onPositionChanged => positionController.stream;
  @override
  Stream<Duration> get onDurationChanged => durationController.stream;

  @override
  Future<void> seek(Duration position) async => log.add('seek ${position.inSeconds}s');

  @override
  Future<void> play(Source source, {double? volume, double? balance, AudioContext? ctx, Duration? position, PlayerMode? mode}) async {
    final bytesSource = source as BytesSource;
    log.add('play ${String.fromCharCodes(bytesSource.bytes)}');
    mimeTypes.add(bytesSource.mimeType);
  }

  @override
  Future<void> pause() async => log.add('pause');
  @override
  Future<void> resume() async => log.add('resume');
  @override
  Future<void> stop() async => log.add('stop');
  @override
  Future<void> dispose() async => log.add('dispose');
}

List<Post> postsFor(List<String> ids) => ids.map((id) => Post(postId: id, posterId: 'artist-$id')).toList();

PostBatch page(List<String> ids, {required bool hasMore}) =>
    PostBatch(posts: postsFor(ids), nextCursor: ids.isEmpty ? null : ids.last, hasMore: hasMore);

void main() {
  test('loadMorePosts appends pages and passes the cursor along', () async {
    final service = FakeAudioService([
      page(['a', 'b'], hasMore: true),
      page(['c', 'd'], hasMore: false),
    ]);
    final vm = ViewPostsViewModel(service);

    await vm.loadMorePosts();
    expect(vm.posts.map((p) => p.postId), ['a', 'b']);
    expect(vm.hasMore, isTrue);

    await vm.loadMorePosts();
    expect(vm.posts.map((p) => p.postId), ['a', 'b', 'c', 'd']);
    expect(vm.hasMore, isFalse);
    expect(service.cursorsRequested, [null, 'b']);
  });

  test('stops loading once the feed is exhausted', () async {
    final service = FakeAudioService([page(['a'], hasMore: false)]);
    final vm = ViewPostsViewModel(service);

    await vm.loadMorePosts();
    await vm.loadMorePosts();
    expect(service.calls, 1);
  });

  test('ignores a second load while one is already running', () async {
    final service = FakeAudioService([page(['a'], hasMore: true)])..gate = Completer();
    final vm = ViewPostsViewModel(service);

    final first = vm.loadMorePosts();
    expect(vm.isLoading, isTrue);
    await vm.loadMorePosts(); // should return immediately
    service.gate!.complete();
    await first;

    expect(service.cursorsRequested.length, 1);
    expect(vm.isLoading, isFalse);
  });

  test('keeps going when a page comes back empty but has more', () async {
    // Every post on page 1 failed to download, so it is empty.
    final service = FakeAudioService([
      const PostBatch(posts: [], nextCursor: 'x', hasMore: true),
      page(['y'], hasMore: false),
    ]);
    final vm = ViewPostsViewModel(service);

    await vm.loadMorePosts();
    expect(vm.posts.map((p) => p.postId), ['y']);
    expect(service.cursorsRequested, [null, 'x']);
  });

  test('sets errorMessage on failure and keeps existing posts', () async {
    final service = FakeAudioService([page(['a'], hasMore: true), page(['b'], hasMore: false)]);
    final vm = ViewPostsViewModel(service);
    await vm.loadMorePosts();

    service.shouldThrow = true;
    await vm.loadMorePosts();
    expect(vm.errorMessage, isNotNull);
    expect(vm.posts.map((p) => p.postId), ['a']);
    expect(vm.isLoading, isFalse);

    service.shouldThrow = false; // retry succeeds and clears the error
    await vm.loadMorePosts();
    expect(vm.errorMessage, isNull);
    expect(vm.posts.map((p) => p.postId), ['a', 'b']);
  });

  test('refresh clears the feed and starts from the first page', () async {
    final service = FakeAudioService([
      page(['a'], hasMore: false),
      page(['new'], hasMore: false),
    ]);
    final vm = ViewPostsViewModel(service);
    await vm.loadMorePosts();

    await vm.refresh();
    expect(vm.posts.map((p) => p.postId), ['new']);
    expect(service.cursorsRequested, [null, null]);
  });

  test('notifies listeners when loading starts and finishes', () async {
    final vm = ViewPostsViewModel(FakeAudioService([page(['a'], hasMore: false)]));
    var notifications = 0;
    vm.addListener(() => notifications++);

    await vm.loadMorePosts();
    expect(notifications, 2);
  });

  group('playback', () {
    late FakeAudioService service;
    late FakePlayer player;
    late ViewPostsViewModel vm;
    late Post a, b;

    setUp(() async {
      service = FakeAudioService([page(['a', 'b'], hasMore: false)]);
      player = FakePlayer();
      vm = ViewPostsViewModel(service, playerFactory: () => player);
      await vm.loadMorePosts();
      a = vm.posts[0];
      b = vm.posts[1];
    });

    test('loading the feed downloads no audio', () {
      expect(service.audioRequests, isEmpty);
    });

    test('first tap downloads and plays; next taps pause and resume', () async {
      await vm.togglePlayback(a);
      expect(vm.isPlaying(a), isTrue);
      expect(service.audioRequests, ['a']);

      await vm.togglePlayback(a);
      expect(vm.isPlaying(a), isFalse);

      await vm.togglePlayback(a);
      expect(vm.isPlaying(a), isTrue);
      expect(player.log, ['play a', 'pause', 'resume']);
      expect(service.audioRequests, ['a']); // no re-download
    });

    test('playing another post stops the first', () async {
      await vm.togglePlayback(a);
      await vm.togglePlayback(b);

      expect(vm.isPlaying(a), isFalse);
      expect(vm.isPlaying(b), isTrue);
      expect(player.log, ['play a', 'stop', 'play b']);
    });

    test('replaying a cached track does not download it again', () async {
      await vm.togglePlayback(a);
      await vm.togglePlayback(b);
      await vm.togglePlayback(a);

      expect(service.audioRequests, ['a', 'b']);
      expect(vm.isPlaying(a), isTrue);
    });

    test('shows loading while audio downloads', () async {
      service.audioGates['a'] = Completer();
      final playing = vm.togglePlayback(a);
      await Future<void>.delayed(Duration.zero);
      expect(vm.isAudioLoading(a), isTrue);
      expect(vm.isPlaying(a), isFalse);

      service.audioGates['a']!.complete();
      await playing;
      expect(vm.isAudioLoading(a), isFalse);
      expect(vm.isPlaying(a), isTrue);
    });

    test('tapping another post mid-download discards the stale download', () async {
      service.audioGates['a'] = Completer();
      final first = vm.togglePlayback(a);
      await Future<void>.delayed(Duration.zero);

      await vm.togglePlayback(b);
      service.audioGates['a']!.complete();
      await first;

      expect(vm.isPlaying(b), isTrue);
      expect(vm.isPlaying(a), isFalse);
      expect(player.log.where((e) => e.startsWith('play')), ['play b']);
    });

    test('tapping a post again mid-download cancels it', () async {
      service.audioGates['a'] = Completer();
      final first = vm.togglePlayback(a);
      await Future<void>.delayed(Duration.zero);

      await vm.togglePlayback(a); // cancel
      service.audioGates['a']!.complete();
      await first;

      expect(vm.isAudioLoading(a), isFalse);
      expect(vm.isPlaying(a), isFalse);
      expect(player.log, isEmpty);
    });

    test('a failed download marks only that post with an error', () async {
      service.brokenAudio.add('a');
      await vm.togglePlayback(a);

      expect(vm.hasAudioError(a), isTrue);
      expect(vm.hasAudioError(b), isFalse);
      expect(vm.isPlaying(a), isFalse);

      service.brokenAudio.clear(); // retry succeeds and clears the error
      await vm.togglePlayback(a);
      expect(vm.hasAudioError(a), isFalse);
      expect(vm.isPlaying(a), isTrue);
    });

    test('track finishing resets so the next tap plays from the start', () async {
      await vm.togglePlayback(a);
      player.completeController.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(vm.isPlaying(a), isFalse);

      await vm.togglePlayback(a);
      expect(player.log, ['play a', 'play a']);
    });

    test("plays with the post's own mimeType", () async {
      final wav = a.copyWith(mimeType: 'audio/wav');
      await vm.togglePlayback(wav);
      expect(player.mimeTypes, ['audio/wav']);
    });

    test('falls back to audio/mpeg when a post has no mimeType', () async {
      final legacy = a.copyWith(mimeType: '');
      await vm.togglePlayback(legacy);
      expect(player.mimeTypes, ['audio/mpeg']);
    });

    test('dispose releases the player', () {
      vm.togglePlayback(a);
      vm.dispose();
      expect(player.log, contains('dispose'));
    });
  });

  group('scrub bar', () {
    late FakeAudioService service;
    late FakePlayer player;
    late ViewPostsViewModel vm;
    late Post a, b;

    setUp(() async {
      service = FakeAudioService([page(['a', 'b'], hasMore: false)]);
      player = FakePlayer();
      vm = ViewPostsViewModel(service, playerFactory: () => player);
      await vm.loadMorePosts();
      a = vm.posts[0];
      b = vm.posts[1];
    });

    Future<void> tick() => Future<void>.delayed(Duration.zero);

    test('progress follows the player once a track is playing', () async {
      await vm.togglePlayback(a);
      player.durationController.add(const Duration(minutes: 3));
      player.positionController.add(const Duration(seconds: 42));
      await tick();

      expect(vm.progress.value.duration, const Duration(minutes: 3));
      expect(vm.progress.value.position, const Duration(seconds: 42));
    });

    test('isActive is true while playing and while paused', () async {
      expect(vm.isActive(a), isFalse);
      await vm.togglePlayback(a);
      expect(vm.isActive(a), isTrue);
      await vm.togglePlayback(a); // pause
      expect(vm.isActive(a), isTrue);
      expect(vm.isActive(b), isFalse);
    });

    test('position ticks update progress without rebuilding the whole feed', () async {
      await vm.togglePlayback(a);
      var feedRebuilds = 0;
      vm.addListener(() => feedRebuilds++);

      for (var s = 1; s <= 5; s++) {
        player.positionController.add(Duration(seconds: s));
      }
      await tick();

      expect(vm.progress.value.position, const Duration(seconds: 5));
      expect(feedRebuilds, 0);
    });

    test('seek moves the player and the thumb', () async {
      await vm.togglePlayback(a);
      player.durationController.add(const Duration(minutes: 3));
      await tick();

      await vm.seek(a, const Duration(seconds: 90));
      expect(player.log.last, 'seek 90s');
      expect(vm.progress.value.position, const Duration(seconds: 90));
    });

    test('seek is clamped to the track length', () async {
      await vm.togglePlayback(a);
      player.durationController.add(const Duration(minutes: 3));
      await tick();

      await vm.seek(a, const Duration(minutes: 10));
      expect(player.log.last, 'seek 180s');
    });

    test('seek on a post that is not loaded does nothing', () async {
      await vm.togglePlayback(a);
      await vm.seek(b, const Duration(seconds: 30));
      expect(player.log.where((e) => e.startsWith('seek')), isEmpty);
    });

    test('progress resets when switching tracks and when a track finishes', () async {
      await vm.togglePlayback(a);
      player.durationController.add(const Duration(minutes: 3));
      player.positionController.add(const Duration(seconds: 42));
      await tick();

      await vm.togglePlayback(b);
      expect(vm.progress.value.position, Duration.zero);
      expect(vm.progress.value.duration, isNull);

      player.positionController.add(const Duration(seconds: 10));
      await tick();
      player.completeController.add(null);
      await tick();
      expect(vm.progress.value, same(PlaybackProgress.zero));
      expect(vm.isActive(b), isFalse);
    });

    test('a download finishing after dispose does not crash', () async {
      service.audioGates['a'] = Completer();
      final playing = vm.togglePlayback(a);
      await tick();
      vm.dispose();
      service.audioGates['a']!.complete();
      await playing; // would throw if progress were updated after dispose
    });
  });
}
