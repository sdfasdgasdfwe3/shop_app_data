import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Sends lightweight visit/login events to `znam.space` and fetches admin visit stats.
class AnalyticsService {
  final String baseUrl;
  final http.Client _client;

  AnalyticsService({
    this.baseUrl = 'https://znam.space',
    http.Client? client,
  }) : _client = client ?? http.Client();

  /// Tracks an app open or partner login event. Never throws so UI is unaffected.
  Future<void> trackVisit({
    required String event,
    String? partnerId,
    String? partnerFio,
  }) async {
    try {
      var pid = partnerId?.trim() ?? '';
      var fio = partnerFio?.trim() ?? '';

      if (pid.isEmpty) {
        final prefs = await SharedPreferences.getInstance();
        final userStr = prefs.getString('saved_auth_user');
        if (userStr != null && userStr.isNotEmpty) {
          final user = jsonDecode(userStr);
          if (user is Map) {
            pid = (user['partnerId'] ?? user['login'] ?? '').toString().trim();
            fio = (user['partnerFio'] ?? user['partnerName'] ?? '')
                .toString()
                .trim();
          }
        }
      }

      await _client
          .post(
            Uri.parse('$baseUrl/api/analytics/visit'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'event': event,
              'partnerId': pid,
              'partnerFio': fio,
              'platform': kIsWeb ? 'web' : 'mobile',
              'timestamp': DateTime.now().toIso8601String(),
            }),
          )
          .timeout(const Duration(seconds: 6));
    } catch (_) {}
  }

  /// Fetches daily visit statistics for the admin panel, or `null` if unavailable.
  Future<Map<String, dynamic>?> fetchVisitStats() async {
    try {
      final res = await _client
          .get(Uri.parse('$baseUrl/api/analytics/stats'))
          .timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        if (data is Map<String, dynamic> && data['success'] == true) {
          return data;
        }
      }
    } catch (_) {}
    return null;
  }
}
