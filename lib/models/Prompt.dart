//Created by Adam Montgomery 12/5/2026

class Prompt {
  final String promptId;
  final String promptText;
  final String status;

  Prompt({
    required this.promptId,
    required this.promptText,
    this.status = 'active',
  });

  factory Prompt.fromJson(Map<String, dynamic> json) {
    return Prompt(
      promptId: json['promptId'] ?? '',
      promptText: json['promptText'] ?? '',
      status: json['status'] ?? 'active',
    );
  }
}