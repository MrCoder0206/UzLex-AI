import 'answer_source.dart';

class ChatRequest {
  const ChatRequest({
    required this.message,
    this.conversationId,
    this.language = 'uz',
    this.selectedArticleId,
  });

  final String message;
  final String? conversationId;
  final String language;
  final String? selectedArticleId;

  Map<String, dynamic> toJson() => {
    'message': message,
    if (conversationId != null) 'conversation_id': conversationId,
    'language': language,
    if (selectedArticleId != null) 'selected_article_id': selectedArticleId,
  };
}

class ChatResponse {
  const ChatResponse({
    required this.conversationId,
    required this.answer,
    required this.sources,
    this.confidence,
    required this.model,
    required this.requestId,
  });

  final String conversationId;
  final String answer;
  final List<AnswerSource> sources;
  final double? confidence;
  final String model;
  final String requestId;

  factory ChatResponse.fromJson(Map<String, dynamic> json) {
    final answer = json['answer'];
    if (answer is! String || answer.isEmpty) {
      throw const FormatException('Invalid or missing answer');
    }

    final rawSources = json['sources'];
    if (rawSources is! List) {
      throw const FormatException('Invalid or missing sources');
    }

    final sources = rawSources
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException('Invalid source item');
          }
          return AnswerSource.fromJson(item);
        })
        .toList(growable: false);

    return ChatResponse(
      conversationId: (json['conversation_id'] as String?) ?? '',
      answer: answer,
      sources: sources,
      confidence: (json['confidence'] as num?)?.toDouble(),
      model: (json['model'] as String?) ?? '',
      requestId: (json['request_id'] as String?) ?? '',
    );
  }
}
