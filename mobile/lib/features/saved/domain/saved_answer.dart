import '../../assistant/domain/answer_source.dart';

class SavedAnswer {
  const SavedAnswer({
    required this.id,
    required this.question,
    required this.answer,
    required this.sources,
    required this.createdAt,
  });

  final String id;
  final String question;
  final String answer;
  final List<AnswerSource> sources;
  final DateTime createdAt;
}
