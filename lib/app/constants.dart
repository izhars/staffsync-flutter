class AppConstants {
  static const String appName = 'Employee Management';
  static const String appVersion = '1.0.2';

  // Dynamic API URL (override at build time with --dart-define=API_BASE_URL=https://...)
  static String baseUrl = const String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.1.51:7000',
  );

  static String apiBaseUrl = '$baseUrl/api';
  static String socketBaseUrl = baseUrl;

  static void updateBaseUrl(String url) {
    baseUrl = url;
    apiBaseUrl = '$baseUrl/api';
    socketBaseUrl = baseUrl;
  }

  // Timeout & Retry
  static const Duration apiTimeout = Duration(seconds: 30);
  static const Duration socketTimeout = Duration(seconds: 20);
  static const Duration reconnectDelay = Duration(seconds: 3);

  static const int maxRetries = 3;
  static const int maxReconnectAttempts = 5;
}
