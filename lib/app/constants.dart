class AppConstants {
 static const String appName = 'Employee Management';
 static const String appVersion = '1.0.0';

 // Supabase Configuration
 static const String supabaseUrl =
     'https://vzlkumplevtzmncglmrm.supabase.co';

 static const String supabasePublishableKey =
     'sb_publishable_uwhRn6397GgYA0_gt78BXg_Crb4UTYN';

 // Dynamic API URL
 static String baseUrl = 'http://192.168.1.51:7000';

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

 // Services
 static const String olaApiKey =
     '81BdA7HuHsQVRzEShFlU0BZTyAjpmDBaxd4zBmiJ';
}