//Created by Adam Montgomery 12/5/2026
import'CloudflareKeyService.dart';
import '../models/Post.dart';
import 'package:cloud_firestore/cloud_firestore.dart';


class PostService{ 
  final FirebaseFirestore _db;
  PostService({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

   Future<void> uploadPost({required Post post}) async {
    final docRef = _db.collection('posts').doc(post.postId);
    final data = post.toJson();
    data['createdAt'] = FieldValue.serverTimestamp();
    try {
      await docRef.set(data);
    } catch (e) {
      throw Exception('Firestore Upload Error: $e');
    }
  }

 Future<Post?> downloadPost({required String postId}) async {
   try {
    final docSnapshot = await _db.collection('posts').doc(postId).get();
    if (docSnapshot.exists && docSnapshot.data() != null) {
      print("Success: Retrieved post metadata for $postId");
      return Post.fromJson(docSnapshot.data()!);
    } else {
      print("No post found with ID $postId");
      return null;
    }
  } catch (e) {
    throw Exception("Firestore Fetch error: $e");
  }
 }

 /// Fetches up to [limit] posts' metadata, ordered by postId.
 /// Pass the last postId of the previous page as [startAfterPostId] to get the next page.
 // TODO: order by a createdAt timestamp (newest first) once Post has one.
  Future<List<Post>> downloadPostBatch({int limit = 10, String? startAfterPostId}) async {
    try {
      Query<Map<String, dynamic>> query = _db
          .collection('posts')
          .where('status', isEqualTo: 'published')
          .orderBy('createdAt', descending: true);
      if (startAfterPostId != null) {
        final cursorDoc = await _db.collection('posts').doc(startAfterPostId).get();
        if (cursorDoc.exists) query = query.startAfterDocument(cursorDoc);
      }
      final snapshot = await query.limit(limit).get();
      return snapshot.docs.map((doc) => Post.fromJson(doc.data())).toList();
    } catch (e) {
      throw Exception('Firestore Batch Fetch Error: $e');
    }
  }

 Future<void> deletePost(String postId) async {
  try {
    await _db.collection('posts').doc(postId).delete();
    print("Success: Firestore document $postId deleted");
  } catch (e) {
    throw Exception("Firestore Delete Error: $e");
  }
}
  Future<List<Post>> fetchPostsByPoster(String posterId) async {
    try {
      final snap = await _db
          .collection('posts')
          .where('posterId', isEqualTo: posterId)
          .orderBy('createdAt', descending: true)
          .get();
      return snap.docs.map((d) => Post.fromJson(d.data())).toList();
    } catch (e) {
      throw Exception('Firestore Fetch By Poster Error: $e');
    }
  }
}