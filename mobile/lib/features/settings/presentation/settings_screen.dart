import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/state/app_settings.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../l10n/app_localizations.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final settings = ref.watch(appSettingsProvider);
    final controller = ref.read(appSettingsProvider.notifier);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
      children: [
        Text(
          strings.settingsTitle,
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 18),
        _SectionHeading(
          title: strings.appearance,
          icon: Icons.palette_outlined,
        ),
        const SizedBox(height: 10),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.chooseTheme,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 13),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _ThemeChoice(
                    mode: ThemeMode.system,
                    selected: settings.themeMode,
                    label: strings.themeSystem,
                    icon: Icons.brightness_auto_rounded,
                    onSelected: controller.setThemeMode,
                  ),
                  _ThemeChoice(
                    mode: ThemeMode.light,
                    selected: settings.themeMode,
                    label: strings.themeLight,
                    icon: Icons.light_mode_rounded,
                    onSelected: controller.setThemeMode,
                  ),
                  _ThemeChoice(
                    mode: ThemeMode.dark,
                    selected: settings.themeMode,
                    label: strings.themeDark,
                    icon: Icons.dark_mode_rounded,
                    onSelected: controller.setThemeMode,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _SectionHeading(
          title: strings.interfaceLanguage,
          icon: Icons.translate_rounded,
        ),
        const SizedBox(height: 10),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              _LanguageChoice(
                locale: const Locale('uz'),
                selected: settings.locale,
                label: strings.languageUz,
                flag: 'UZ',
                onSelected: controller.setLocale,
              ),
              const Divider(height: 1, indent: 54),
              _LanguageChoice(
                locale: const Locale('ru'),
                selected: settings.locale,
                label: strings.languageRu,
                flag: 'RU',
                onSelected: controller.setLocale,
              ),
              const Divider(height: 1, indent: 54),
              _LanguageChoice(
                locale: const Locale('en'),
                selected: settings.locale,
                label: strings.languageEn,
                flag: 'EN',
                onSelected: controller.setLocale,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _SectionHeading(title: strings.about, icon: Icons.info_outline_rounded),
        const SizedBox(height: 10),
        AppCard(
          child: Column(
            children: [
              Row(
                children: [
                  const BrandMark(size: 52),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.appName,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          strings.aboutDescription,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                                height: 1.35,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              _InfoRow(label: strings.version, value: '1.0.0'),
              _InfoRow(
                label: strings.officialSource,
                value: strings.sourceName,
              ),
              _InfoRow(
                label: strings.developer,
                value: strings.developerPlaceholder,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _AboutAction(
                icon: Icons.privacy_tip_outlined,
                title: strings.privacy,
                onTap: () =>
                    _showInfo(context, strings.privacy, strings.privacyBody),
              ),
              const Divider(height: 1, indent: 54),
              _AboutAction(
                icon: Icons.balance_outlined,
                title: strings.disclaimer,
                onTap: () => _showInfo(
                  context,
                  strings.disclaimer,
                  strings.disclaimerBody,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          strings.settingsSavedNotice,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  void _showInfo(BuildContext context, String title, String body) {
    final strings = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Text(body, style: const TextStyle(height: 1.5)),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(strings.close),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
      ],
    );
  }
}

class _ThemeChoice extends StatelessWidget {
  const _ThemeChoice({
    required this.mode,
    required this.selected,
    required this.label,
    required this.icon,
    required this.onSelected,
  });

  final ThemeMode mode;
  final ThemeMode selected;
  final String label;
  final IconData icon;
  final ValueChanged<ThemeMode> onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      selected: mode == selected,
      onSelected: (_) => onSelected(mode),
      avatar: Icon(icon, size: 17),
      label: Text(label),
      showCheckmark: false,
    );
  }
}

class _LanguageChoice extends StatelessWidget {
  const _LanguageChoice({
    required this.locale,
    required this.selected,
    required this.label,
    required this.flag,
    required this.onSelected,
  });

  final Locale locale;
  final Locale selected;
  final String label;
  final String flag;
  final ValueChanged<Locale> onSelected;

  @override
  Widget build(BuildContext context) {
    final isSelected = locale.languageCode == selected.languageCode;
    return ListTile(
      onTap: () => onSelected(locale),
      leading: Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          flag,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
        ),
      ),
      title: Text(label),
      trailing: Icon(
        isSelected ? Icons.check_circle_rounded : Icons.circle_outlined,
        color: isSelected ? Theme.of(context).colorScheme.primary : null,
        size: 21,
      ),
      minTileHeight: 56,
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}

class _AboutAction extends StatelessWidget {
  const _AboutAction({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(title, style: Theme.of(context).textTheme.bodyMedium),
      trailing: const Icon(Icons.chevron_right_rounded),
      minTileHeight: 56,
    );
  }
}
