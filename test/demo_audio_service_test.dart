//Adam Montgomery 11/28/2026
//This file was created with the help of Claude code!
//Updated 2026/11/29: PostService.downloadPostBatch now orders by createdAt
//descending and filters status == 'published'. Seed loop writes explicit
//timestamps directly to the fake DB so ordering is deterministic.
import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_storage_mocks/firebase_storage_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tether_social/models/Post.dart';
import 'package:tether_social/services/CloudStorageService.dart';
import 'package:tether_social/services/CloudflareKeyService.dart';
import 'package:tether_social/services/DemoAudioService.dart';
import 'package:tether_social/services/EncryptionService.dart';
import 'package:tether_social/services/PostService.dart';

//to run test:
//flutter test test/demo_audio_service_test.dart

void main() {
  group('DemoAudioService.downloadBatch', () {
    late DemoAudioService service;
    final encryption = EncryptionService();

    // post-01 .. post-12. post-03 has no audio file, post-05 has no key.
    final postIds = List.generate(12, (i) => 'post-${(i + 1).toString().padLeft(2, '0')}');
    const missingAudio = 'post-03';
    const missingKey = 'post-05';

    Uint8List audioFor(String postId) => Uint8List.fromList(utf8.encode('audio of $postId'));

    setUp(() async {
      final fakeDb = FakeFirebaseFirestore();
      final mockStorage = MockFirebaseStorage();
      final postService = PostService(db: fakeDb);
      final storageService = CloudStorageService(storage: mockStorage);
      final keys = <String, String>{};

      for (var i = 0; i < postIds.length; i++) {
        final id = postIds[i];
        // Flip the clock: post-01 is newest, post-12 is oldest. Written
        // directly so PostService.uploadPost's serverTimestamp() does not
        // override these deterministic values.
        final createdAt = Timestamp.fromMillisecondsSinceEpoch(
          (postIds.length - i) * 1000,
        );
        await fakeDb.collection('posts').doc(id).set({
          'postId': id,
          'posterId': 'artist-$id',
          'title': 'Title $id',
          'genre': 'Lo-fi',
          'description': '',
          'lookingFor': '',
          'assetStoragePath': 'audio/$id.mp3',
          'mimeType': 'audio/mpeg',
          'status': 'published',
          'createdAt': createdAt,
        });

        final encrypted = encryption.encrypt(audioFor(id));
        if (id != missingAudio) {
          await storageService.uploadAudio(trackId: id, audio: encrypted.encryptedAudio);
        }
        if (id != missingKey) {
          keys[id] = EncryptionService.keyToHex(encrypted.key);
        }
      }

      // Fake Cloudflare worker: 200 with the key, or 404 if the key doesn't exist.
      final mockClient = MockClient((request) async {
        final key = keys[request.url.queryParameters['trackId']];
        return key == null ? http.Response('Not found', 404) : http.Response(key, 200);
      });

      service = DemoAudioService(
        cloudflare: CloudflareKeyService(client: mockClient),
        cloudStorage: storageService,
        encryptionService: encryption,
        postService: postService,
      );
    });

    test('skips posts whose key is missing without failing the batch', () async {
      final batch = await service.downloadBatch();

      final ids = batch.posts.map((p) => p.postId).toList();
      expect(ids, isNot(contains(missingKey)));
      // Missing audio is only discovered at play time, so that post stays.
      expect(ids, contains(missingAudio));
      expect(batch.posts.length, 9); // 10 fetched, 1 discarded
    });

    test('attaches decryption keys but does not download audio', () async {
      final batch = await service.downloadBatch();

      for (final post in batch.posts) {
        expect(post.decryptionKey, isNotNull);
        expect(post.audioBytes, isNull);
        expect(post.posterId, 'artist-${post.postId}');
      }
    });

    test('downloadAudio returns correctly decrypted audio', () async {
      // post-01 is newest under the seeded ordering, so it is on page 1.
      final batch = await service.downloadBatch();
      final post = batch.posts.firstWhere((p) => p.postId == 'post-01');

      expect(await service.downloadAudio(post), audioFor('post-01'));
    });

    test('downloadAudio throws when the audio file is missing', () async {
      final batch = await service.downloadBatch();
      final post = batch.posts.firstWhere((p) => p.postId == missingAudio);

      expect(service.downloadAudio(post), throwsA(isA<StateError>()));
    });

    test('downloadAudio throws when the post has no key', () async {
      final post = Post(postId: 'post-01', posterId: 'artist-post-01');

      expect(service.downloadAudio(post), throwsA(isA<StateError>()));
    });

    test('paginates through every post exactly once', () async {
      final first = await service.downloadBatch();
      expect(first.hasMore, isTrue);
      // Newest-first: page 1 holds post-01 .. post-10 (post-05 dropped for
      // missing key), so the cursor is the 10th fetched metadata doc.
      expect(first.nextCursor, 'post-10');

      final second = await service.downloadBatch(startAfterPostId: first.nextCursor);
      expect(second.posts.map((p) => p.postId), ['post-11', 'post-12']);
      expect(second.hasMore, isFalse);
    });

    test('cursor advances past a failed post at the end of a page', () async {
      // Under newest-first, the first page of 5 is post-01..post-05; post-05
      // is the key-less one that gets dropped, so the cursor must still be
      // post-05 to avoid re-fetching it forever.
      final first = await service.downloadBatch(batchSize: 5);
      expect(first.posts.map((p) => p.postId), ['post-01', 'post-02', 'post-03', 'post-04']);
      expect(first.nextCursor, 'post-05');

      final second = await service.downloadBatch(batchSize: 5, startAfterPostId: first.nextCursor);
      expect(second.posts.first.postId, 'post-06');
    });

    test('custom batchSize limits the number of posts fetched', () async {
      final batch = await service.downloadBatch(batchSize: 2);
      expect(batch.posts.map((p) => p.postId), ['post-01', 'post-02']);
      expect(batch.hasMore, isTrue);
    });
  });
}