import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.locale = const Locale('uz'),
  });

  final ThemeMode themeMode;
  final Locale locale;

  AppSettings copyWith({ThemeMode? themeMode, Locale? locale}) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    locale: locale ?? this.locale,
  );
}

class AppSettingsController extends Notifier<AppSettings> {
  static const _themeKey = 'uzlex_theme_mode';
  static const _localeKey = 'uzlex_locale';
  static const _supportedLocales = {'uz', 'ru', 'en'};

  bool _loaded = false;

  @override
  AppSettings build() {
    if (!_loaded) {
      _loaded = true;
      _loadFromPrefs();
    }
    return const AppSettings();
  }

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedTheme = prefs.getString(_themeKey);
      final savedLocale = prefs.getString(_localeKey);

      final themeMode = switch (savedTheme) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        'system' => ThemeMode.system,
        _ => state.themeMode,
      };

      final locale =
          (savedLocale != null && _supportedLocales.contains(savedLocale))
          ? Locale(savedLocale)
          : state.locale;

      if (themeMode != state.themeMode || locale != state.locale) {
        state = state.copyWith(themeMode: themeMode, locale: locale);
      }
    } catch (_) {
      // Safe fallback in isolated widget tests without SharedPreferences.
    }
  }

  Future<void> _saveThemeMode(ThemeMode value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_themeKey, value.name);
    } catch (_) {
      // Safe fallback in isolated widget tests.
    }
  }

  Future<void> _saveLocale(Locale value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_localeKey, value.languageCode);
    } catch (_) {
      // Safe fallback in isolated widget tests.
    }
  }

  void setThemeMode(ThemeMode value) {
    state = state.copyWith(themeMode: value);
    _saveThemeMode(value);
  }

  void setLocale(Locale value) {
    state = state.copyWith(locale: value);
    _saveLocale(value);
  }

  void cycleTheme() {
    final next = switch (state.themeMode) {
      ThemeMode.system => ThemeMode.light,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
    };
    setThemeMode(next);
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsController, AppSettings>(
      AppSettingsController.new,
    );
