//Created by Adam Montgomery 12/5/2026

import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/Prompt.dart';
import '../models/Response.dart';


class PromptService{ 
  final FirebaseFirestore _db;
  PromptService({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;
  /// The responses subcollection of one prompt: prompts/{promptId}/responses
  CollectionReference<Map<String, dynamic>> _responses(String promptId) =>
      _db.collection('prompts').doc(promptId).collection('responses');

  /// ViewModel's job made easier by returning the Response object
Future<Response> uploadResponse({
  required String promptId,
  required String responderId,
  required String responseText,
}) async {
  final docRef = _responses(promptId).doc(); // Firestore picks the ID
  final response = Response(
    responseId: docRef.id,
    responderId: responderId,
    responseText: responseText.trim(),
  );
  final data = response.toJson();
  data['respondedAt'] = FieldValue.serverTimestamp();
  try {
    await docRef.set(data);
    return response;
  } catch (e) {
    throw Exception('Firestore Response Upload Error: $e');
  }
}

 /// Returns the one active prompt, or null if no prompt is active.
Future<Prompt?> downloadPrompt() async {
  try {
    final QuerySnapshot<Map<String, dynamic>> snapshot = await _db
        .collection('prompts')
        .where('status', isEqualTo: 'active')
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) {
      print("No active prompt found");
      return null;
    }

    final doc = snapshot.docs.first;
    print("Success: Retrieved active prompt ${doc.id}");
    return Prompt.fromJson({...doc.data(), 'promptId': doc.id});
  } catch (e) {
    throw Exception("Firestore Fetch error: $e");
  }
}

  Future<List<Response>> downloadResponseBatch(
    {required int limit, String? startAfterResponseId, required String promptId}) async {
    try {
      final allResponses = _responses(promptId);
      Query<Map<String, dynamic>> query = allResponses
        .orderBy('respondedAt', descending: true);
      
      if (startAfterResponseId != null) {
        final cursorDoc = await allResponses
          .doc(startAfterResponseId)
          .get();
        if (cursorDoc.exists) query = query.startAfterDocument(cursorDoc);
      }
      final snapshot = await query.limit(limit).get();
      return snapshot.docs.map((doc) => Response.fromJson(doc.data())).toList();
    } catch (e) {
      throw Exception('Firestore Response Batch Fetch Error: $e');
    }
  }

 Future<void> deleteResponse(String responseId, String promptId) async {
  try {
    await _responses(promptId).doc(responseId).delete();
    print("Success: Firestore document $responseId deleted");
  } catch (e) {
    throw Exception("Firestore Delete Error: $e");
  }
}
  Future<List<Response>> fetchResponsesByPoster(String responderId, String promptId) async {
    try {
      final snap = await _responses(promptId)
          .where('responderId', isEqualTo: responderId)
          .orderBy('respondedAt', descending: true)
          .get();
      return snap.docs.map((d) => Response.fromJson(d.data())).toList();
    } catch (e) {
      throw Exception('Firestore Response Fetch By Poster Error: $e');
    }
  }
}