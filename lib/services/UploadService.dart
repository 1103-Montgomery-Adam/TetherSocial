// UploadService.dart
// Author: Elijah 
// Date: 2026-11-28 (updated: tracksBy for the profile page)
// Edited by Elijah 
//
// Model layer for posting a track: picking an audio file from the device and
// uploading it with its details.
//
// Post record: saved to Firestore through PostService with the full metadata
// (title, genre, description, lookingFor, asset path, mime type, status).
// Audio file upload: encrypted with ChaCha20, stored in Cloud Storage with real
// progress, and its key stored in the Cloudflare key escrow (2026-11-30).
//
// Needs: flutter pub add file_picker   (written for file_picker 13.x)
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:tether_social/models/Post.dart';
import 'package:tether_social/services/CloudflareKeyService.dart';
import 'package:tether_social/services/EncryptionService.dart';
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

/// A cover image picked from the device.
class PickedImage {
  final String fileName;
  final String extension; // lowercase, no dot: "jpg"
  final Uint8List bytes;

  const PickedImage({required this.fileName, required this.extension, required this.bytes});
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
  final FirebaseStorage _storage;
  final CloudflareKeyService _keys;
  final EncryptionService _encryption;

  // Optional parameters allow fakes to be injected in tests.
  UploadService({
    PostService? posts,
    FirebaseStorage? storage,
    CloudflareKeyService? keys,
    EncryptionService? encryption,
  })  : _posts = posts ?? PostService(),
        _storage = storage ?? FirebaseStorage.instance,
        _keys = keys ?? CloudflareKeyService(),
        _encryption = encryption ?? EncryptionService();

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

  static const List<String> allowedImageExtensions = ['jpg', 'jpeg', 'png', 'webp'];
  static const int maxImageBytes = 5 * 1024 * 1024; // 5 MB

  static String imageContentTypeFor(String extension) => switch (extension) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => 'image/jpeg',
      };

  /// Opens the file chooser for a cover image. Returns null if cancelled.
  Future<PickedImage?> pickCoverImage() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: allowedImageExtensions,
    );
    if (file == null) return null;

    final ext = (file.extension ?? '').toLowerCase();
    if (!allowedImageExtensions.contains(ext)) {
      throw const UploadException('Pick a JPG, PNG or WebP image.');
    }
    final Uint8List bytes;
    try {
      bytes = await file.readAsBytes();
    } catch (_) {
      throw const UploadException('Couldn\'t read that image. Try another one.');
    }
    if (bytes.length > maxImageBytes) {
      throw const UploadException('That image is over 5 MB.');
    }
    return PickedImage(fileName: file.name, extension: ext, bytes: bytes);
  }

  // STUB storage
  //static final Map<String, Uint8List> _fakeBucket = {};
  //static final List<UploadedTrack> _fakePosts = [];

  /// Tracks this user has posted, newest first.
  Future<List<UploadedTrack>> tracksBy(String uid) async {
    final posts = await _posts.fetchPostsByPoster(uid);
    return posts
        .map((p) => UploadedTrack(
              id: p.postId,
              ownerUid: p.posterId,
              title: p.title,
              genre: p.genre,
              description: p.description,
              lookingFor: p.lookingFor,
              fileName: p.assetStoragePath.split('/').last,
              sizeBytes: 0,
              createdAt: p.createdAt.toDate(),
            ))
        .toList();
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

  /// Encrypts and uploads the audio, stores its key, then saves the post.
  /// [onProgress] gets 0.0 to 1.0.
  Future<UploadedTrack> uploadTrack({
    required String ownerUid,
    required PickedAudio audio,
    required String title,
    required String genre,
    String description = '',
    String lookingFor = '',
    String artistName = '',
    PickedImage? cover,
    void Function(double progress)? onProgress,
  }) async {
    final id = 'track_${DateTime.now().millisecondsSinceEpoch}';
    // The feed reads audio from audio/<id>.mp3 (CloudStorageService.downloadAudio),
    // so store it there whatever the format. The stored bytes are encrypted, so the
    // extension is only a name; the real format is kept in the post's mimeType.
    final storagePath = 'audio/$id.mp3';
    onProgress?.call(0);

    // 1. Encrypt.
    final EncryptionResult encrypted = _encryption.encrypt(audio.bytes);

    // 2. Upload the encrypted audio, reporting real progress.
    final Reference ref = _storage.ref(storagePath);
    try {
      final UploadTask task = ref.putData(
        encrypted.encryptedAudio,
        SettableMetadata(contentType: 'application/octet-stream'),
      );
      // Byte counts are only meaningful while the upload is running.
      final progressSub = task.snapshotEvents.listen((s) {
        if (s.state == TaskState.running && s.totalBytes > 0) {
          onProgress?.call(0.8 * s.bytesTransferred / s.totalBytes);
        }
      });
      try {
        await task;
      } finally {
        await progressSub.cancel();
      }
      onProgress?.call(0.8);
    } on FirebaseException catch (e) {
      debugPrint('UploadService storage upload failed: $e');
      throw const UploadException('Couldn\'t upload your track. Check your connection and try again.');
    }

    // 3. Store the key. Without it the track can never be played, so undo the upload.
    try {
      await _keys.uploadKey(
        trackId: id,
        encryptionKey: EncryptionService.keyToHex(encrypted.key),
      );
    } catch (e) {
      debugPrint('UploadService key upload failed: $e');
      await _deleteQuietly(() => ref.delete());
      throw const UploadException('Couldn\'t secure your track. Try again.');
    }

    // 3b. Upload the cover art, if any. It isn't encrypted: the feed shows it
    // with a plain image URL.
    String coverArtUrl = '';
    Reference? coverRef;
    if (cover != null) {
      coverRef = _storage.ref('covers/$id.${cover.extension}');
      try {
        await coverRef.putData(
          cover.bytes,
          SettableMetadata(contentType: imageContentTypeFor(cover.extension)),
        );
        coverArtUrl = await coverRef.getDownloadURL();
      } catch (e) {
        debugPrint('UploadService cover upload failed: $e');
        await _deleteQuietly(() => _keys.deleteKey(trackId: id));
        await _deleteQuietly(() => ref.delete());
        throw const UploadException('Couldn\'t upload your cover art. Try again.');
      }
    }
    onProgress?.call(0.9);

    // 4. Save the post last, so the feed only ever sees complete tracks.
    final post = Post(
      postId: id,
      posterId: ownerUid,
      title: title.trim(),
      genre: genre,
      description: description.trim(),
      lookingFor: lookingFor.trim(),
      assetStoragePath: storagePath,
      mimeType: contentTypeFor(audio.extension),
      status: 'published',
      coverArtUrl: coverArtUrl,
      artistName: artistName.trim(),
    );
    try {
      await _posts.uploadPost(post: post);
    } catch (e) {
      debugPrint('UploadService post save failed: $e');
      await _deleteQuietly(() => _keys.deleteKey(trackId: id));
      await _deleteQuietly(() => ref.delete());
      if (coverRef != null) await _deleteQuietly(() => coverRef!.delete());
      throw const UploadException('Could not publish your track. Please try again.');
    }
    onProgress?.call(1);

    return UploadedTrack(
      id: id,
      ownerUid: ownerUid,
      title: post.title,
      genre: post.genre,
      description: post.description,
      lookingFor: post.lookingFor,
      fileName: audio.fileName,
      sizeBytes: audio.sizeBytes,
      createdAt: DateTime.now(),
    );
  }

  /// Runs a cleanup step, logging instead of throwing if it fails, so the
  /// user sees the original error rather than a cleanup error.
  Future<void> _deleteQuietly(Future<void> Function() cleanup) async {
    try {
      await cleanup();
    } catch (e) {
      debugPrint('UploadService cleanup failed (may leave an orphaned file/key): $e');
    }
  }
}
