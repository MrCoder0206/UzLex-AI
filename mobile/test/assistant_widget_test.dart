import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uzlex_ai/app/app.dart';
import 'package:uzlex_ai/app/router/app_router.dart';
import 'package:uzlex_ai/core/errors/app_exception.dart';
import 'package:uzlex_ai/core/state/app_settings.dart';
import 'package:uzlex_ai/features/assistant/data/assistant_repository.dart';
import 'package:uzlex_ai/features/assistant/domain/answer_source.dart';
import 'package:uzlex_ai/features/assistant/domain/chat_models.dart';
import 'package:uzlex_ai/features/constitution/data/constitution_providers.dart';
import 'package:uzlex_ai/features/constitution/domain/constitution_dataset.dart';

class _StubAssistantRepository implements AssistantRepository {
  _StubAssistantRepository(this._handler);

  final Future<ChatResponse> Function(ChatRequest request) _handler;

  @override
  Future<ChatResponse> sendMessage(ChatRequest request) => _handler(request);
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    appRouter.go('/assistant');
  });

  testWidgets(
    'shows loading, assistant response, sources, and navigates to article 154',
    (tester) async {
      final completer = Completer<ChatResponse>();
      final repo = _StubAssistantRepository((_) => completer.future);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            assistantRepositoryProvider.overrideWithValue(repo),
            constitutionArticleProvider(154).overrideWith(
              (ref) async => const ConstitutionArticleRecord(
                id: 'article-154',
                number: 154,
                originalHeading: '154-modda.',
                title: '154-modda.',
                content:
                    'Oʻzbekiston Respublikasining Konstitutsiyasiga oʻzgartirish va qoʻshimchalar…',
                sectionId: 'section-06',
                sectionTitle: 'KONSTITUTSIYANI OʻZGARTIRISH TARTIBI',
                chapterId: null,
                chapterNumber: null,
                chapterTitle: null,
              ),
            ),
          ],
          child: const UzLexApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField),
        'Konstitutsiya qanday o‘zgartiriladi?',
      );
      await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
      await tester.pump();

      expect(find.text('Konstitutsiya qanday o‘zgartiriladi?'), findsOneWidget);
      expect(find.text('Javob tayyorlanmoqda…'), findsOneWidget);

      completer.complete(
        const ChatResponse(
          conversationId: 'conv-154',
          answer: '154-moddaga ko‘ra Konstitutsiyaga o‘zgartirish kiritiladi.',
          sources: [
            AnswerSource(
              articleNumber: 154,
              articleId: 'article-154',
              title: '154-modda.',
              section: 'KONSTITUTSIYANI OʻZGARTIRISH TARTIBI',
              chapter: null,
              excerpt: 'Oʻzbekiston Respublikasining Konstitutsiyasiga…',
              relevanceScore: 0.9,
            ),
          ],
          confidence: 0.9,
          model: 'gemini-3.5-flash-lite',
          requestId: 'req-1',
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('154-moddaga ko‘ra Konstitutsiyaga o‘zgartirish kiritiladi.'),
        findsOneWidget,
      );
      expect(find.text('Manbalar'), findsOneWidget);
      expect(find.text('154-modda'), findsOneWidget);

      await tester.tap(find.text('154-modda'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Konstitutsiyasiga oʻzgartirish va qoʻshimchalar'),
        findsOneWidget,
      );
    },
  );

  testWidgets('hides sources section when backend returns empty sources', (
    tester,
  ) async {
    final repo = _StubAssistantRepository(
      (_) async => const ChatResponse(
        conversationId: 'conv-empty',
        answer: 'Berilgan savolga mos Konstitutsiya moddalari topilmadi.',
        sources: [],
        confidence: 0.0,
        model: 'gemini-3.5-flash-lite',
        requestId: 'req-empty',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [assistantRepositoryProvider.overrideWithValue(repo)],
        child: const UzLexApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Mars haqida');
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();

    expect(
      find.text('Berilgan savolga mos Konstitutsiya moddalari topilmadi.'),
      findsOneWidget,
    );
    expect(find.text('Manbalar'), findsNothing);
  });

  testWidgets('shows localized error banner and supports retry', (
    tester,
  ) async {
    var shouldFail = true;
    final repo = _StubAssistantRepository((_) async {
      if (shouldFail) {
        throw const AppException('No net', type: AppErrorType.network);
      }
      return const ChatResponse(
        conversationId: 'conv-ok',
        answer: 'Muvaffaqiyatli javob.',
        sources: [],
        model: 'gemini-3.5-flash-lite',
        requestId: 'req-ok',
      );
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [assistantRepositoryProvider.overrideWithValue(repo)],
        child: const UzLexApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '25-modda nima?');
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Javob olishda xatolik'), findsOneWidget);
    expect(find.text('Qayta urinish'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Qayta urinish'));
    await tester.pumpAndSettle();

    expect(find.text('Muvaffaqiyatli javob.'), findsOneWidget);
    expect(find.text('Javob olishda xatolik'), findsNothing);
  });

  testWidgets('localizes error banner in uz, ru and en', (tester) async {
    final repo = _StubAssistantRepository(
      (_) async =>
          throw const AppException('Rate limit', type: AppErrorType.rateLimit),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [assistantRepositoryProvider.overrideWithValue(repo)],
        child: const UzLexApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Savol');
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Javob olishda xatolik'), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(NavigationBar)),
    );
    container.read(appSettingsProvider.notifier).setLocale(const Locale('ru'));
    await tester.pumpAndSettle();
    expect(find.text('Ошибка при получении ответа'), findsOneWidget);

    container.read(appSettingsProvider.notifier).setLocale(const Locale('en'));
    await tester.pumpAndSettle();
    expect(find.text('Error getting answer'), findsOneWidget);
  });
}
