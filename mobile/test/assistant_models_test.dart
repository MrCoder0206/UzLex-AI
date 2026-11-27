import 'package:flutter_test/flutter_test.dart';
import 'package:uzlex_ai/features/assistant/domain/answer_source.dart';
import 'package:uzlex_ai/features/assistant/domain/chat_models.dart';

void main() {
  group('ChatRequest', () {
    test('serializes required and optional fields', () {
      const req = ChatRequest(
        message: '27-modda nima?',
        conversationId: 'conv-1',
        language: 'uz',
        selectedArticleId: 'article-027',
      );

      expect(req.toJson(), {
        'message': '27-modda nima?',
        'conversation_id': 'conv-1',
        'language': 'uz',
        'selected_article_id': 'article-027',
      });
    });

    test('omits null optional fields', () {
      const req = ChatRequest(message: 'Salom', language: 'ru');

      expect(req.toJson(), {'message': 'Salom', 'language': 'ru'});
    });
  });

  group('ChatResponse & AnswerSource', () {
    test('parses valid response with sources including nullable chapter', () {
      final response = ChatResponse.fromJson({
        'conversation_id': 'c1',
        'answer': 'Konstitutsiyani o‘zgartirish tartibi 154-moddada.',
        'sources': [
          {
            'article_number': 154,
            'article_id': 'article-154',
            'title': '154-modda.',
            'section': 'KONSTITUTSIYANI OʻZGARTIRISH TARTIBI',
            'chapter': null,
            'excerpt': 'Oʻzbekiston Respublikasining Konstitutsiyasiga…',
            'relevance_score': 0.91,
          },
        ],
        'confidence': 0.91,
        'model': 'gemini-3.5-flash-lite',
        'request_id': 'req-123',
      });

      expect(response.conversationId, 'c1');
      expect(response.sources, hasLength(1));
      expect(response.sources.first.articleNumber, 154);
      expect(response.sources.first.chapter, isNull);
      expect(response.sources.first.relevanceScore, 0.91);
    });

    test('parses empty sources list', () {
      final response = ChatResponse.fromJson({
        'conversation_id': 'c2',
        'answer': 'Topilmadi.',
        'sources': <dynamic>[],
        'confidence': 0.0,
        'model': 'gemini-3.5-flash-lite',
        'request_id': 'req-124',
      });

      expect(response.sources, isEmpty);
      expect(response.confidence, 0.0);
    });

    test('throws FormatException on invalid payload', () {
      expect(
        () => ChatResponse.fromJson({'sources': <dynamic>[]}),
        throwsFormatException,
      );
      expect(
        () => AnswerSource.fromJson({'title': 'missing number'}),
        throwsFormatException,
      );
    });
  });
}
