// UploadService.dart
// Author: Elijah 
// Date: 2026-11-28 (updated: tracksBy for the profile page)
//
// Model layer for posting a track: picking an audio file from the device and
// uploading it with its details.
//
// Post record: saved to Firestore through the team's PostService (postId and
// posterId only, because that's all the Post model holds right now).
// Audio file + title/genre/etc.: STILL A STUB, kept in memory until Cloud
// Storage exists and Post gets those fields. Swap the bodies marked STUB for
// the calls named in the comments. The viewmodel and view won't need to change.
//
// Needs: flutter pub add file_picker   (written for file_picker 13.x)
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:tether_social/models/Post.dart';
import 'package:tether_social/services/PostService.dart';

class PickedAudio {
  final String fileName;
  final String extension; // lowercase, no dot: "mp3"
  final Uint8List bytes;

  const PickedAudio({required this.fileName, required this.extension, required this.bytes});

  int get sizeBytes => bytes.length;

  /// e.g. "4.2 MB"
  String get sizeLabel {
    final mb = sizeBytes / (1024 * 1024);
    return mb >= 1 ? '${mb.toStringAsFixed(1)} MB' : '${(sizeBytes / 1024).round()} KB';
  }
}

class UploadedTrack {
  final String id;
  final String ownerUid;
  final String title;
  final String genre;
  final String description;
  final String lookingFor;
  final String fileName;
  final int sizeBytes;
  final DateTime createdAt;

  const UploadedTrack({
    required this.id,
    required this.ownerUid,
    required this.title,
    required this.genre,
    required this.description,
    required this.lookingFor,
    required this.fileName,
    required this.sizeBytes,
    required this.createdAt,
  });
}

class UploadException implements Exception {
  final String message;
  const UploadException(this.message);
  @override
  String toString() => message;
}

class UploadService {
  final PostService _posts;
  UploadService({PostService? posts}) : _posts = posts ?? PostService();

  static const List<String> allowedExtensions = ['mp3', 'wav', 'm4a', 'aac', 'flac', 'ogg'];
  static const int maxSizeBytes = 50 * 1024 * 1024; // 50 MB

  static const Map<String, String> _contentTypes = {
    'mp3': 'audio/mpeg',
    'wav': 'audio/wav',
    'm4a': 'audio/mp4',
    'aac': 'audio/aac',
    'flac': 'audio/flac',
    'ogg': 'audio/ogg',
  };

  static String contentTypeFor(String extension) =>
      _contentTypes[extension] ?? 'application/octet-stream';

  // STUB storage
  static final Map<String, Uint8List> _fakeBucket = {};
  static final List<UploadedTrack> _fakePosts = [];

  /// Tracks this user has posted, newest first.
  /// STUB: reads the in-memory list. Firebase: query 'posts' where posterId == uid.
  Future<List<UploadedTrack>> tracksBy(String uid) async {
    return _fakePosts.where((t) => t.ownerUid == uid).toList().reversed.toList();
  }

  /// Opens the device's file chooser. Returns null if the user cancels.
  /// Throws UploadException if the file is the wrong type or too big.
  Future<PickedAudio?> pickAudioFile() async {
    // file_picker 13+: pickFile() returns null if the user cancels.
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: allowedExtensions,
    );
    if (file == null) return null;

    final ext = (file.extension ?? '').toLowerCase();
    if (!allowedExtensions.contains(ext)) {
      throw UploadException('Pick an audio file (${allowedExtensions.join(', ')}).');
    }
    final Uint8List bytes;
    try {
      bytes = await file.readAsBytes();
    } catch (_) {
      throw const UploadException('Couldn\'t read that file. Try another one.');
    }
    if (bytes.length > maxSizeBytes) {
      throw const UploadException('That file is over 50 MB.');
    }
    return PickedAudio(fileName: file.name, extension: ext, bytes: bytes);
  }

  /// Uploads the audio and saves the post. [onProgress] gets 0.0 to 1.0.
  Future<UploadedTrack> uploadTrack({
    required String ownerUid,
    required PickedAudio audio,
    required String title,
    required String genre,
    String description = '',
    String lookingFor = '',
    void Function(double progress)? onProgress,
  }) async {
    final id = 'track_${DateTime.now().millisecondsSinceEpoch}';

    // STUB: pretend to upload in 10 steps.
    // Firebase: final task = FirebaseStorage.instance
    //     .ref('tracks/$ownerUid/$id.${audio.extension}')
    //     .putData(audio.bytes, SettableMetadata(contentType: contentTypeFor(audio.extension)));
    //   task.snapshotEvents.listen((s) => onProgress?.call(s.bytesTransferred / s.totalBytes));
    //   await task;
    for (var i = 1; i <= 10; i++) {
      await Future.delayed(const Duration(milliseconds: 150));
      onProgress?.call(i / 10);
    }
    _fakeBucket[id] = audio.bytes;

    final track = UploadedTrack(
      id: id,
      ownerUid: ownerUid,
      title: title.trim(),
      genre: genre,
      description: description.trim(),
      lookingFor: lookingFor.trim(),
      fileName: audio.fileName,
      sizeBytes: audio.sizeBytes,
      createdAt: DateTime.now(),
    );

    // Real: save the post record to Firestore via the team's PostService.
    // Once Post has title/genre/description/lookingFor fields, pass them here too.
    await _posts.uploadPost(post: Post(postId: id, posterId: ownerUid));

    // STUB: keep the extra details in memory until Post can hold them.
    // Encryption (later): upload this track's key with Adam's CloudflareKeyService.
    _fakePosts.add(track);
    return track;
  }
}
