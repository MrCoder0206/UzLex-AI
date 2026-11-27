import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uzlex_ai/app/app.dart';
import 'package:uzlex_ai/core/state/app_settings.dart';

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
    'keeps chat messages local and explains that AI is not connected',
    (tester) async {
      await tester.pumpWidget(const ProviderScope(child: UzLexApp()));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Test savolim');
      await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Test savolim'), findsOneWidget);
      expect(
        find.textContaining('savolingiz serverga yuborilmadi'),
        findsOneWidget,
      );
      expect(find.textContaining('Savolga javob'), findsNothing);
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

  testWidgets('constitution screen shows structure without fabricated text', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: UzLexApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Konstitutsiya').last);
    await tester.pumpAndSettle();
    expect(find.text('Bo‘limlar'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Konstitutsiya matni hali ilovaga kiritilmagan'),
      findsOneWidget,
    );
    expect(find.textContaining('Modda 1:'), findsNothing);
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
