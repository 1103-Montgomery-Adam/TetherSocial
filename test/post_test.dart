// Adam Montgomery
// November 9th, 2026 (updated 2026-11-29: metadata fields)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tether_social/models/Post.dart';

void main() {
  group('Post Model', () {
    test('toJson includes metadata and excludes in-memory fields', () {
      final post = Post(
        postId: 'p1',
        posterId: 'u1',
        title: 'Late Bus Home',
        genre: 'Lo-fi',
        description: 'Recorded on a 4-track.',
        lookingFor: 'Open to remixes',
        assetStoragePath: 'audio/p1.mp3',
        mimeType: 'audio/mpeg',
        status: 'published',
      );
      final json = post.toJson();
      expect(json['title'], 'Late Bus Home');
      expect(json['genre'], 'Lo-fi');
      expect(json['assetStoragePath'], 'audio/p1.mp3');
      expect(json.containsKey('createdAt'), false); // written by PostService
      expect(json.containsKey('decryptionKey'), false);
      expect(json.containsKey('audioBytes'), false);
    });

    test('fromJson round-trips metadata and survives a missing timestamp', () {
      final post = Post(
        postId: 'p1', posterId: 'u1', title: 'T', genre: 'G',
        createdAt: Timestamp.fromMillisecondsSinceEpoch(1000),
      );
      final back = Post.fromJson(post.toJson());
      expect(back.title, 'T');
      expect(back.genre, 'G');

      // No createdAt in map -> defaults to epoch 0, does not throw.
      final noTs = Post.fromJson({'postId': 'x'});
      expect(noTs.createdAt.millisecondsSinceEpoch, 0);
      expect(noTs.status, 'published');
    });

    test('copyWith replaces fields and keeps the rest', () {
      final post = Post(postId: 'p1', posterId: 'u1', title: 'Old');
      final copy = post.copyWith(title: 'New', genre: 'Rock');
      expect(copy.title, 'New');
      expect(copy.genre, 'Rock');
      expect(copy.posterId, 'u1');
    });
  });
}