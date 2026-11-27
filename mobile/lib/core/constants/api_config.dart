abstract final class ApiConfig {
  // Override for a physical device or production with --dart-define.
  static const baseUrl = String.fromEnvironment(
    'UZLEX_API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );
  static const apiPrefix = '/api/v1';
}
