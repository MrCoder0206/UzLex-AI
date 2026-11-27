import 'answer_source.dart';

enum ChatRole { user, assistant }

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.createdAt,
    this.sources = const [],
    this.confidence,
    this.model,
    this.requestId,
  });

  final String id;
  final ChatRole role;
  final String text;
  final DateTime createdAt;
  final List<AnswerSource> sources;
  final double? confidence;
  final String? model;
  final String? requestId;
}
