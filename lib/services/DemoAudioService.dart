//Elijah Gutierrez 11/8/2026

import 'dart:typed_data';
import 'package:tether_social/services/CloudflareKeyService.dart';
import 'package:tether_social/services/CloudStorageService.dart';
import 'package:tether_social/services/PostService.dart';
import 'package:tether_social/services/EncryptionService.dart';
import '../models/Post.dart';
import '../models/PostBatch.dart';
// Demo-only service for the audio demo screen.
class DemoAudioService {
  final CloudflareKeyService _cloudflare;
  final CloudStorageService _cloudStorage;
  final EncryptionService _encryptionService;
  final PostService postService;

  // Optional parameters allow fakes to be injected in tests.
  DemoAudioService({
    CloudflareKeyService? cloudflare,
    CloudStorageService? cloudStorage,
    EncryptionService? encryptionService,
    PostService? postService,
  })  : _cloudflare = cloudflare ?? CloudflareKeyService(),
        _cloudStorage = cloudStorage ?? CloudStorageService(),
        _encryptionService = encryptionService ?? EncryptionService(),
        postService = postService ?? PostService();
  // fake bucket for stubbing functions
  //static final Map<String, Uint8List> _fakeBucket = {};
  // Placeholder key until real encryption is added.
  static const String _demoKey = '123';

  Future<void> upload({required String trackId, required Uint8List audio}) async {
    final EncryptionResult encryptionData = _encryptionService.encrypt(audio);
    await _cloudStorage.uploadAudio(trackId: trackId, audio: encryptionData.encryptedAudio);
    await _cloudflare.uploadKey(trackId: trackId, encryptionKey: EncryptionService.keyToHex(encryptionData.key));
    final demoPost = Post(postId: trackId, posterId: "Bobby", audioBytes: null);
    await postService.uploadPost(post: demoPost);    
  }

  Future<Uint8List?> download({required String trackId}) async {
    final Uint8List? encryptedAudio = await _cloudStorage.downloadAudio(trackId: trackId);
    final String rawKey = await _cloudflare.fetchKey(trackId: trackId);
    final Uint8List key = EncryptionService.keyFromHex(rawKey);
    if (encryptedAudio != null){
      final audio = _encryptionService.decrypt(encryptedAudio, key);
      return audio;
    }
    return null;
    // if (audio == null) return null;
    // await _cloudflare.fetchKey(trackId: trackId); // not used yet, shows the Cloudflare st
    // final post = await postService.downloadPost(postId: trackId); // not used yet 
    // return audio;
  }

  /// Downloads up to [batchSize] posts' metadata and decryption keys.
  ///
  /// Audio is NOT downloaded here; call [downloadAudio] when a post is played.
  /// For the first page leave [startAfterPostId] null; for later pages pass the
  /// previous batch's `nextCursor`. A post whose Cloudflare key can't be
  /// retrieved is skipped, so the batch may hold fewer than [batchSize] posts.
  /// Throws only if the Firestore metadata query fails.
  Future<PostBatch> downloadBatch({String? startAfterPostId, int batchSize = 10}) async {
    final List<Post> metadata = await postService.downloadPostBatch(
      limit: batchSize,
      startAfterPostId: startAfterPostId,
    );

    // Fetch every post's key in parallel; failed posts come back as null.
    final List<Post?> results = await Future.wait(metadata.map(_attachDecryptionKey));

    return PostBatch(
      posts: results.whereType<Post>().toList(),
      // The cursor comes from the metadata, not the surviving posts, so a failed
      // post at the end of a page is skipped next time instead of retried forever.
      nextCursor: metadata.isEmpty ? null : metadata.last.postId,
      hasMore: metadata.length == batchSize,
    );
  }

  /// Fetches a post's key from Cloudflare and attaches it to the post.
  /// Returns null instead of throwing so one bad post can't fail the batch.
  Future<Post?> _attachDecryptionKey(Post metadata) async {
    try {
      final String rawKey = await _cloudflare.fetchKey(trackId: metadata.postId);
      return metadata.copyWith(decryptionKey: EncryptionService.keyFromHex(rawKey));
    } catch (e) {
      print("DemoAudioService: skipping post ${metadata.postId}: $e");
      return null;
    }
  }

  /// Downloads a post's encrypted audio from Cloud Storage and decrypts it
  /// with the key attached by [downloadBatch]. Throws if the post has no key,
  /// the file can't be found, or decryption fails.
  Future<Uint8List> downloadAudio(Post post) async {
    final Uint8List? key = post.decryptionKey;
    if (key == null) {
      throw StateError('Post ${post.postId} has no decryption key');
    }
    final Uint8List? encryptedAudio = await _cloudStorage.downloadAudio(trackId: post.postId);
    if (encryptedAudio == null) {
      throw StateError('Audio for post ${post.postId} not found in Cloud Storage');
    }
    return _encryptionService.decrypt(encryptedAudio, key);
  }

  Future<void> delete({required String trackId}) async {
    await _cloudStorage.deleteAudio(trackId: trackId);
    await _cloudflare.deleteKey(trackId: trackId);
    await postService.deletePost(trackId);
  }
}
