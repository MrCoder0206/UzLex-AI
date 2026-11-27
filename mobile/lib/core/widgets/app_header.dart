import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import '../state/app_settings.dart';
import 'brand_mark.dart';

class AppHeader extends ConsumerWidget {
  const AppHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final settings = ref.watch(appSettingsProvider);
    final controller = ref.read(appSettingsProvider.notifier);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 14),
      child: Row(
        children: [
          const BrandMark(size: 42),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.appName,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.35,
                  ),
                ),
                Text(
                  strings.tagline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip:
                '${strings.theme}: ${_themeLabel(strings, settings.themeMode)}',
            onPressed: controller.cycleTheme,
            icon: Icon(switch (settings.themeMode) {
              ThemeMode.system => Icons.brightness_auto_rounded,
              ThemeMode.light => Icons.light_mode_rounded,
              ThemeMode.dark => Icons.dark_mode_rounded,
            }, color: AppColors.primary),
          ),
          PopupMenuButton<Locale>(
            tooltip: strings.language,
            initialValue: settings.locale,
            onSelected: controller.setLocale,
            icon: const Icon(Icons.translate_rounded),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: const Locale('uz'),
                child: Text(strings.languageUz),
              ),
              PopupMenuItem(
                value: const Locale('ru'),
                child: Text(strings.languageRu),
              ),
              PopupMenuItem(
                value: const Locale('en'),
                child: Text(strings.languageEn),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _themeLabel(AppLocalizations strings, ThemeMode mode) =>
      switch (mode) {
        ThemeMode.system => strings.themeSystem,
        ThemeMode.light => strings.themeLight,
        ThemeMode.dark => strings.themeDark,
      };
}
