import 'dart:typed_data';

class Post {
  final String postId;    
  final String posterId;
  final Uint8List? audioBytes; 

  /// ChaCha20 key for this post's audio, fetched from Cloudflare.
  /// Kept in memory only: deliberately left out of toJson/fromJson so it is
  /// never written to Firestore.
  final Uint8List? decryptionKey;

  Post({
    required this.postId,
    required this.posterId,
    this.audioBytes,
    this.decryptionKey,
  });

  factory Post.fromJson(Map<String, dynamic> json) {
  return Post(
    postId: json['postId'] ?? '',
    posterId: json['posterId'] ?? '',
  );
  }

  /// Returns a copy of this post with the given fields replaced.
  /// Update this when new fields are added to Post.
  Post copyWith({
    String? postId,
    String? posterId,
    Uint8List? audioBytes,
    Uint8List? decryptionKey,
  }) {
    return Post(
      postId: postId ?? this.postId,
      posterId: posterId ?? this.posterId,
      audioBytes: audioBytes ?? this.audioBytes,
      decryptionKey: decryptionKey ?? this.decryptionKey,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'postId': postId,
      'posterId': posterId,
    };
  }
}
