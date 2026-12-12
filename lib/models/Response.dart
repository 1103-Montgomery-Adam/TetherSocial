//Created by Adam Montgomery 12/5/2026
import 'package:cloud_firestore/cloud_firestore.dart';

class Response {
  final String responseId;
  //Responses are anonomous, however id collected in case innappropriate
  //response is sent, and to retrieve a user's responses
  final String responderId;

  final String responseText;
  final Timestamp respondedAt;

  //milliseconds since epch is just a placeholder for our Response object.
  //This is not the value that will live in firestore!
  Response({
    required this.responseId,
    required this.responderId,
    required this.responseText,
    Timestamp? respondedAt,
  }) : respondedAt = respondedAt ?? Timestamp.fromMillisecondsSinceEpoch(0);

  factory Response.fromJson(Map<String, dynamic> json) {
    final rawRespondedAt = json['respondedAt'];
    return Response(
      responseId: json['responseId'] ?? '',
      responderId: json['responderId'] ?? '',
      responseText: json['responseText'] ?? '',
      respondedAt: rawRespondedAt is Timestamp ? rawRespondedAt : null,
    );
  }

  //respondedAt ommitted, set by server later on.
  Map<String, dynamic> toJson() {
    return {
      'responseId': responseId,
      'responderId': responderId,
      'responseText': responseText,
    };
  }
}