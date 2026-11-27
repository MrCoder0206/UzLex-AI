abstract final class ApiConfig {
  static const _primaryBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const _legacyBaseUrl = String.fromEnvironment('UZLEX_API_BASE_URL');

  /// Backend base URL.
  ///
  /// Override at build/run time with `--dart-define=API_BASE_URL=https://...`
  /// (or `--dart-define=UZLEX_API_BASE_URL=...`).
  /// Defaults to the Android emulator host for debug builds. Release builds
  /// must provide a public HTTPS host with `--dart-define=API_BASE_URL=...`.
  static String get baseUrl {
    const isRelease = bool.fromEnvironment('dart.vm.product');
    final configuredUrl = _primaryBaseUrl.isNotEmpty
        ? _primaryBaseUrl
        : _legacyBaseUrl;
    if (isRelease) {
      final uri = Uri.tryParse(configuredUrl);
      final host = uri?.host.toLowerCase() ?? '';
      final isIpAddress =
          RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(host) ||
          host.contains(':');
      if (uri == null ||
          uri.scheme != 'https' ||
          host.isEmpty ||
          host == 'localhost' ||
          host.endsWith('.localhost') ||
          host.endsWith('.local') ||
          isIpAddress) {
        throw StateError(
          'Release builds require a public HTTPS API_BASE_URL domain.',
        );
      }
      return configuredUrl;
    }
    if (configuredUrl.isNotEmpty) return configuredUrl;
    return 'http://10.0.2.2:8000';
  }

  static const apiPrefix = '/api/v1';
  static const connectTimeout = Duration(seconds: 10);
  static const receiveTimeout = Duration(seconds: 45);
}
