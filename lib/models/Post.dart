//Updated by Jackson Palmer, 11/28/26
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';

class Post {
  final String postId;
  final String posterId;

  final String title;
  final String genre;
  final String description;
  final String lookingFor;

  /// Storage path to the encrypted audio, e.g. 'audio/<postId>.mp3'.
  /// Not a download URL — generate one at read time if ever needed.
  final String assetStoragePath;
  final String mimeType;

  /// Server timestamp on write; when reading old docs without it, falls back
  /// to epoch 0 so ordering never throws.
  final Timestamp createdAt;

  /// 'published' by default. The AI-detection branch will introduce
  /// 'pending' / 'held' / 'failed'.
  final String status;

  /// ChaCha20 key for this post's audio, fetched from Cloudflare.
  /// Kept in memory only: deliberately left out of toJson/fromJson so it is
  /// never written to Firestore.
  final Uint8List? decryptionKey;

  final Uint8List? audioBytes;

  Post({
    required this.postId,
    required this.posterId,
    this.title = '',
    this.genre = '',
    this.description = '',
    this.lookingFor = '',
    this.assetStoragePath = '',
    this.mimeType = 'audio/mpeg',
    Timestamp? createdAt,
    this.status = 'published',
    this.decryptionKey,
    this.audioBytes,
  }) : createdAt = createdAt ?? Timestamp.fromMillisecondsSinceEpoch(0);

  factory Post.fromJson(Map<String, dynamic> json) {
    final rawCreatedAt = json['createdAt'];
    return Post(
      postId: json['postId'] ?? '',
      posterId: json['posterId'] ?? '',
      title: json['title'] ?? '',
      genre: json['genre'] ?? '',
      description: json['description'] ?? '',
      lookingFor: json['lookingFor'] ?? '',
      assetStoragePath: json['assetStoragePath'] ?? '',
      mimeType: json['mimeType'] ?? 'audio/mpeg',
      createdAt: rawCreatedAt is Timestamp ? rawCreatedAt : null,
      status: json['status'] ?? 'published',
    );
  }

  /// Returns a copy of this post with the given fields replaced.
  /// Update this whenever new fields are added to Post.
  Post copyWith({
    String? postId,
    String? posterId,
    String? title,
    String? genre,
    String? description,
    String? lookingFor,
    String? assetStoragePath,
    String? mimeType,
    Timestamp? createdAt,
    String? status,
    Uint8List? decryptionKey,
    Uint8List? audioBytes,
  }) {
    return Post(
      postId: postId ?? this.postId,
      posterId: posterId ?? this.posterId,
      title: title ?? this.title,
      genre: genre ?? this.genre,
      description: description ?? this.description,
      lookingFor: lookingFor ?? this.lookingFor,
      assetStoragePath: assetStoragePath ?? this.assetStoragePath,
      mimeType: mimeType ?? this.mimeType,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      decryptionKey: decryptionKey ?? this.decryptionKey,
      audioBytes: audioBytes ?? this.audioBytes,
    );
  }

  /// Firestore document body. `createdAt` is written separately by
  /// PostService using FieldValue.serverTimestamp(), so it is omitted here.
  /// decryptionKey and audioBytes are intentionally excluded.
  Map<String, dynamic> toJson() {
    return {
      'postId': postId,
      'posterId': posterId,
      'title': title,
      'genre': genre,
      'description': description,
      'lookingFor': lookingFor,
      'assetStoragePath': assetStoragePath,
      'mimeType': mimeType,
      'status': status,
    };
  }
}