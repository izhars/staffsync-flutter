import 'dart:convert';
import 'package:http/http.dart' as http;
import '../app/constants.dart';

class TunnelConfigService {
  static Future<bool> fetchLatestUrl() async {
    try {
      final response = await http.get(
        Uri.parse(
          '${AppConstants.supabaseUrl}/rest/v1/tunnel_config?id=eq.1&select=base_url',
        ),
        headers: {
          'apikey': AppConstants.supabasePublishableKey,
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        return false;
      }

      final data = jsonDecode(response.body);

      if (data is List && data.isNotEmpty) {
        final url = data[0]['base_url'] as String;

        if (url.startsWith('https://') || url.startsWith('http://')) {
          AppConstants.updateBaseUrl(url);
          return true;
        }
      }

      return false;
    } catch (e) {
      print('Tunnel URL fetch error: $e');
      return false;
    }
  }
}