// Jackson Palmer
// 11-10-26 (updated 2026-11-29: metadata schema + createdAt ordering)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tether_social/models/Post.dart';
import 'package:tether_social/services/PostService.dart';

void main() {
  group('PostService', () {
    late FakeFirebaseFirestore fakeDb;
    late PostService postService;

    Post sample(String id, {String poster = 'artist-456', String status = 'published', int ts = 0}) =>
        Post(
          postId: id,
          posterId: poster,
          title: 'Title $id',
          genre: 'Lo-fi',
          assetStoragePath: 'audio/$id.mp3',
          createdAt: Timestamp.fromMillisecondsSinceEpoch(ts),
          status: status,
        );

    setUp(() {
      fakeDb = FakeFirebaseFirestore();
      postService = PostService(db: fakeDb);
    });

    test('uploadPost saves metadata to Firestore', () async {
      await postService.uploadPost(post: sample('post-123'));
      final snap = await fakeDb.collection('posts').doc('post-123').get();
      expect(snap.exists, isTrue);
      expect(snap.data()?['title'], 'Title post-123');
      expect(snap.data()?['status'], 'published');
    });

    test('downloadPost round-trips the metadata', () async {
      await postService.uploadPost(post: sample('post-123'));
      final p = await postService.downloadPost(postId: 'post-123');
      expect(p, isNotNull);
      expect(p!.title, 'Title post-123');
      expect(p.assetStoragePath, 'audio/post-123.mp3');
    });

    test('downloadPost returns null when missing', () async {
      expect(await postService.downloadPost(postId: 'nope'), isNull);
    });

    test('deletePost removes the document', () async {
      await postService.uploadPost(post: sample('post-123'));
      await postService.deletePost('post-123');
      final snap = await fakeDb.collection('posts').doc('post-123').get();
      expect(snap.exists, isFalse);
    });

    test('fetchPostsByPoster returns only that artist\'s posts', () async {
      await postService.uploadPost(post: sample('a', poster: 'u1'));
      await postService.uploadPost(post: sample('b', poster: 'u2'));
      final mine = await postService.fetchPostsByPoster('u1');
      expect(mine.map((p) => p.postId), ['a']);
    });

    test('downloadPostBatch returns published posts', () async {
      await postService.uploadPost(post: sample('pub', ts: 1000));
      await postService.uploadPost(post: sample('held', status: 'held', ts: 2000));
      final page = await postService.downloadPostBatch(limit: 10);
      expect(page.every((p) => p.status == 'published'), isTrue);
      expect(page.map((p) => p.postId), contains('pub'));
      expect(page.map((p) => p.postId), isNot(contains('held')));
    });
  });
}