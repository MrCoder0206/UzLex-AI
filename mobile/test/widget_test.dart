import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uzlex_ai/app/app.dart';
import 'package:uzlex_ai/core/state/app_settings.dart';
import 'package:uzlex_ai/features/assistant/data/assistant_repository.dart';
import 'package:uzlex_ai/features/assistant/domain/chat_models.dart';
import 'package:uzlex_ai/features/constitution/data/constitution_repository.dart';
import 'package:uzlex_ai/features/constitution/data/constitution_providers.dart';

class _MockAssistantRepository implements AssistantRepository {
  @override
  Future<ChatResponse> sendMessage(ChatRequest request) async {
    return const ChatResponse(
      conversationId: 'test-conv',
      answer: 'Test AI javobi.',
      sources: [],
      model: 'gemini-3.5-flash-lite',
      requestId: 'test-req',
    );
  }
}

void main() {
  testWidgets('localizes app and Material/Cupertino widgets in all languages', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: UzLexApp()));
    await tester.pumpAndSettle();

    final navigationBar = find.byType(NavigationBar);
    final container = ProviderScope.containerOf(tester.element(navigationBar));
    const locales = <(String, String)>[
      ('uz', 'Yordamchi'),
      ('ru', 'Помощник'),
      ('en', 'Assistant'),
    ];

    for (final (languageCode, assistantLabel) in locales) {
      container
          .read(appSettingsProvider.notifier)
          .setLocale(Locale(languageCode));
      await tester.pumpAndSettle();

      expect(find.text(assistantLabel), findsWidgets);
      final context = tester.element(navigationBar);
      expect(Localizations.localeOf(context).languageCode, languageCode);
      expect(Directionality.of(context), TextDirection.ltr);
      expect(
        MaterialLocalizations.of(
          context,
        ).formatMediumDate(DateTime(2026, 11, 27)),
        isNotEmpty,
      );
      expect(CupertinoLocalizations.of(context).datePickerMonth(1), isNotEmpty);
    }
  });

  testWidgets('shows the assistant and all four primary destinations', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: UzLexApp()));
    await tester.pumpAndSettle();

    expect(find.text('UzLex AI'), findsOneWidget);
    expect(
      find.text('Assalomu alaykum! Men UzLex AI yordamchisiman.'),
      findsOneWidget,
    );
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Yordamchi'), findsOneWidget);
    expect(find.text('Konstitutsiya'), findsOneWidget);
    expect(find.text('Saqlanganlar'), findsOneWidget);
    expect(find.text('Sozlamalar'), findsOneWidget);
  });

  testWidgets(
    'sends chat message to assistant repository and displays response',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            assistantRepositoryProvider.overrideWithValue(
              _MockAssistantRepository(),
            ),
          ],
          child: const UzLexApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Test savolim');
      await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Test savolim'), findsOneWidget);
      expect(find.text('Test AI javobi.'), findsOneWidget);
    },
  );

  testWidgets('language and theme choices update app settings', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: UzLexApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sozlamalar').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Qorong‘i'));
    await tester.pumpAndSettle();
    var container = ProviderScope.containerOf(
      tester.element(find.byType(NavigationBar)),
    );
    expect(container.read(appSettingsProvider).themeMode, ThemeMode.dark);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    container = ProviderScope.containerOf(
      tester.element(find.byType(NavigationBar)),
    );
    expect(container.read(appSettingsProvider).locale.languageCode, 'en');
    expect(find.text('Settings'), findsNWidgets(2));
  });

  testWidgets('constitution screen renders provider-backed section data', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          constitutionHomeProvider.overrideWith(
            (ref) async => const ConstitutionHomeData(
              title: 'OʻZBEKISTON RESPUBLIKASI KONSTITUTSIYASI',
              preambleHeading: 'MUQADDIMA',
              preamble: 'test fixture',
              chaptersCount: 27,
              articlesCount: 155,
              sections: [
                ConstitutionSectionSummary(
                  id: 'section-01',
                  number: 1,
                  title: 'ASOSIY PRINSIPLAR',
                  originalHeading: 'BIRINCHI BOʻLIM. ASOSIY PRINSIPLAR',
                  chapterCount: 4,
                  articleCount: 18,
                ),
              ],
            ),
          ),
        ],
        child: const UzLexApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Konstitutsiya').last);
    for (var attempt = 0; attempt < 20; attempt++) {
      await tester.pump(const Duration(milliseconds: 250));
      if (find.text('ASOSIY PRINSIPLAR').evaluate().isNotEmpty) break;
    }
    expect(find.text('Bo‘limlar'), findsOneWidget);
    expect(find.text('ASOSIY PRINSIPLAR'), findsOneWidget);
  });

  testWidgets(
    'settings remains usable on a compact viewport with larger text',
    (tester) async {
      tester.view.physicalSize = const Size(360, 760);
      tester.view.devicePixelRatio = 1;
      tester.binding.platformDispatcher.textScaleFactorTestValue = 1.35;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(
        tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
      );

      await tester.pumpWidget(const ProviderScope(child: UzLexApp()));
      await tester.pumpAndSettle();
      final initialLayoutError = tester.takeException();
      expect(
        initialLayoutError,
        isNull,
        reason: 'initial layout: $initialLayoutError',
      );
      await tester.tap(find.text('Sozlamalar').last);
      await tester.pumpAndSettle();

      expect(find.text('Ko‘rinish'), findsOneWidget);
      final layoutError = tester.takeException();
      expect(layoutError, isNull, reason: '$layoutError');
    },
  );
}
