//Adam Montgomery 11/30/2026
//This file was created with the help of Claude code!
import 'dart:convert';
import 'dart:typed_data';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_storage_mocks/firebase_storage_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tether_social/services/CloudStorageService.dart';
import 'package:tether_social/services/CloudflareKeyService.dart';
import 'package:tether_social/services/DemoAudioService.dart';
import 'package:tether_social/services/PostService.dart';
import 'package:tether_social/services/UploadService.dart';

//to run test:
//flutter test test/upload_service_test.dart

void main() {
  late FakeFirebaseFirestore fakeDb;
  late MockFirebaseStorage mockStorage;
  late Map<String, String> keyStore; // fake Cloudflare key escrow
  late bool keyServerDown;
  late PostService postService;
  late CloudflareKeyService keys;
  late UploadService uploads;

  final audio = PickedAudio(
    fileName: 'late_bus_home.wav',
    extension: 'wav',
    bytes: Uint8List.fromList(utf8.encode('pretend this is a wav file')),
  );

  setUp(() {
    fakeDb = FakeFirebaseFirestore();
    mockStorage = MockFirebaseStorage();
    keyStore = {};
    keyServerDown = false;

    final client = MockClient((request) async {
      if (keyServerDown) return http.Response('error', 500);
      final id = request.url.queryParameters['trackId']!;
      switch (request.method) {
        case 'POST':
          keyStore[id] = request.body;
          return http.Response('ok', 200);
        case 'GET':
          final key = keyStore[id];
          return key == null ? http.Response('Not found', 404) : http.Response(key, 200);
        case 'DELETE':
          keyStore.remove(id);
          return http.Response('ok', 200);
      }
      return http.Response('bad method', 405);
    });

    postService = PostService(db: fakeDb);
    keys = CloudflareKeyService(client: client);
    uploads = UploadService(posts: postService, storage: mockStorage, keys: keys);
  });

  Future<UploadedTrack> upload({void Function(double)? onProgress}) => uploads.uploadTrack(
        ownerUid: 'artist-1',
        audio: audio,
        title: '  Late Bus Home  ',
        genre: 'Lo-fi',
        onProgress: onProgress,
      );

  test('an uploaded track appears in the feed and plays back correctly', () async {
    final track = await upload();

    final feed = DemoAudioService(
      cloudflare: keys,
      cloudStorage: CloudStorageService(storage: mockStorage),
      postService: postService,
    );
    final batch = await feed.downloadBatch();
    expect(batch.posts.map((p) => p.postId), [track.id]);

    final post = batch.posts.single;
    expect(post.title, 'Late Bus Home');
    expect(post.mimeType, 'audio/wav');
    expect(await feed.downloadAudio(post), audio.bytes);
  });

  test('stores encrypted bytes, not the original audio', () async {
    final track = await upload();

    final stored = await mockStorage.ref('audio/${track.id}.mp3').getData();
    expect(stored, isNotNull);
    expect(stored, isNot(audio.bytes));
    expect(keyStore[track.id], isNotNull);
  });

  test('reports progress from 0 to 1', () async {
    final progress = <double>[];
    await upload(onProgress: progress.add);

    expect(progress.first, 0);
    expect(progress.last, 1);
    for (var i = 1; i < progress.length; i++) {
      expect(progress[i], greaterThanOrEqualTo(progress[i - 1]));
    }
  });

  test('if the key upload fails, no post is saved and the file is removed', () async {
    keyServerDown = true;

    await expectLater(upload(), throwsA(isA<UploadException>()));

    final posts = await fakeDb.collection('posts').get();
    expect(posts.docs, isEmpty);
    final files = await mockStorage.ref('audio').listAll();
    expect(files.items, isEmpty);
  });
}
