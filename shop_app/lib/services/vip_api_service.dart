import 'dart:convert';
import 'package:http/http.dart' as http;

/// HTTP client for VIP access management, auto-registration, and structure terminations.
class VipApiService {
  final String baseUrl;
  final http.Client _client;

  VipApiService({
    this.baseUrl = 'https://znam.space',
    http.Client? client,
  }) : _client = client ?? http.Client();

  /// Normalizes a partner ID by stripping common Russian/English prefixes.
  static String cleanPartnerId(String raw) {
    return raw
        .toLowerCase()
        .replaceAll(RegExp(r'^(?:id|ид)[\s:#№-]*', caseSensitive: false), '')
        .trim();
  }

  /// Checks whether [partnerId] has VIP access or a pending access request.
  /// Retries transient failures automatically up to 3 times.
  Future<Map<String, dynamic>?> checkVipStatus(
    String partnerId, {
    int maxAttempts = 3,
    Duration timeout = const Duration(seconds: 12),
  }) async {
    final uri = Uri.parse(
      '$baseUrl/api/vip/status?partnerId=${Uri.encodeComponent(partnerId)}',
    );
    Object? lastError;

    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final res = await _client.get(uri).timeout(timeout);
        if (res.statusCode == 200) {
          final data = jsonDecode(utf8.decode(res.bodyBytes));
          if (data is Map<String, dynamic> && data['success'] == true) {
            return data;
          }
          return null;
        }
        lastError = Exception('HTTP ${res.statusCode}');
      } catch (e) {
        lastError = e;
      }

      if (attempt < maxAttempts) {
        await Future.delayed(Duration(milliseconds: 400 * attempt));
      }
    }

    throw lastError ?? Exception('VIP status check failed');
  }

  /// Verifies a sponsor by [query] and returns the raw response map.
  Future<Map<String, dynamic>?> verifySponsor(String query) async {
    final clean = cleanPartnerId(query);
    final uri = Uri.parse(
      '$baseUrl/api/sponsor?sid=${Uri.encodeComponent(clean)}&sponsor=${Uri.encodeComponent(clean)}',
    );
    final res = await _client.get(uri).timeout(const Duration(seconds: 25));
    if (res.statusCode == 200) {
      return Map<String, dynamic>.from(
        jsonDecode(utf8.decode(res.bodyBytes)),
      );
    }
    return null;
  }

  /// Loads VIP auto-registration queue items for [partnerId].
  Future<List<Map<String, dynamic>>?> loadRegistrations(
    String partnerId,
  ) async {
    final uri = Uri.parse(
      '$baseUrl/api/vip/auto-registrations?partnerId=${Uri.encodeComponent(partnerId)}',
    );
    final res = await _client.get(uri).timeout(const Duration(seconds: 25));
    if (res.statusCode == 200) {
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      if (data['success'] == true && data['registrations'] is List) {
        final all = List<Map<String, dynamic>>.from(data['registrations']);
        return all
            .where((r) => (r['vipPartnerId'] ?? '').toString() == partnerId)
            .toList();
      }
    }
    return null;
  }

  /// Enqueues a new VIP auto-registration request.
  Future<Map<String, dynamic>> startAutoRegistration(
    Map<String, dynamic> payload,
  ) async {
    final res = await _client
        .post(
          Uri.parse('$baseUrl/api/vip/auto-register'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 25));
    return Map<String, dynamic>.from(jsonDecode(utf8.decode(res.bodyBytes)));
  }

  /// Submits a captcha solution for an in-flight VIP registration.
  Future<Map<String, dynamic>> submitRegistrationCaptcha({
    required String registrationId,
    required String partnerId,
    required String captcha,
  }) async {
    final res = await _client
        .post(
          Uri.parse('$baseUrl/api/vip/submit-captcha'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'id': registrationId,
            'partnerId': partnerId,
            'captcha': captcha,
          }),
        )
        .timeout(const Duration(seconds: 30));
    return Map<String, dynamic>.from(jsonDecode(utf8.decode(res.bodyBytes)));
  }

  /// Requests a refreshed captcha image for [registrationId].
  Future<Map<String, dynamic>> refreshRegistrationCaptcha({
    required String registrationId,
    required String partnerId,
  }) async {
    final res = await _client
        .post(
          Uri.parse('$baseUrl/api/vip/refresh-captcha'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'id': registrationId, 'partnerId': partnerId}),
        )
        .timeout(const Duration(seconds: 20));
    return Map<String, dynamic>.from(jsonDecode(utf8.decode(res.bodyBytes)));
  }

  /// Deletes a saved VIP auto-registration record.
  Future<void> deleteRegistration({
    required String registrationId,
    required String partnerId,
  }) async {
    await _client.post(
      Uri.parse('$baseUrl/api/vip/delete-registration'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'id': registrationId, 'partnerId': partnerId}),
    );
  }

  /// Re-authenticates via `/api/login` when session tickets expire.
  Future<Map<String, dynamic>?> reauthLogin({
    required String username,
    required String password,
  }) async {
    final res = await _client
        .post(
          Uri.parse('$baseUrl/api/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'username': username, 'password': password}),
        )
        .timeout(const Duration(seconds: 25));
    if (res.statusCode == 200) {
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      if (data['success'] == true && data['user'] != null) {
        return Map<String, dynamic>.from(data['user']);
      }
    }
    return null;
  }

  /// Loads structure termination analysis for [partnerId].
  Future<Map<String, dynamic>?> loadTerminations({
    required String partnerId,
    required String ticket,
    required String guid,
    required String utckt,
  }) async {
    final uri = Uri.parse(
      '$baseUrl/api/vip/terminations?partnerId=${Uri.encodeComponent(partnerId)}'
      '&ticket=${Uri.encodeComponent(ticket)}'
      '&guid=${Uri.encodeComponent(guid)}'
      '&utckt=${Uri.encodeComponent(utckt)}'
      '&login=${Uri.encodeComponent(partnerId)}',
    );
    final res = await _client.get(uri).timeout(const Duration(seconds: 25));
    if (res.statusCode == 200) {
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      if (data is Map<String, dynamic> && data['success'] == true) {
        return data;
      }
    }
    return null;
  }

  /// Sends a VIP access request from a non-VIP partner.
  Future<Map<String, dynamic>> requestVipAccess({
    required String partnerId,
    required String fio,
    required String phone,
    required String comment,
  }) async {
    final res = await _client
        .post(
          Uri.parse('$baseUrl/api/vip/request'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'partnerId': partnerId,
            'fio': fio,
            'phone': phone,
            'comment': comment,
          }),
        )
        .timeout(const Duration(seconds: 25));
    return Map<String, dynamic>.from(jsonDecode(utf8.decode(res.bodyBytes)));
  }

  /// Loads pending VIP requests and allowed IDs for the admin modal.
  Future<Map<String, dynamic>?> loadAdminRequests() async {
    final res = await _client
        .get(Uri.parse('$baseUrl/api/vip/requests'))
        .timeout(const Duration(seconds: 25));
    if (res.statusCode == 200) {
      return Map<String, dynamic>.from(
        jsonDecode(utf8.decode(res.bodyBytes)),
      );
    }
    return null;
  }

  /// Grants or revokes VIP access for [partnerId].
  Future<bool> setPartnerAccess({
    required String partnerId,
    required bool allow,
  }) async {
    final clean = cleanPartnerId(partnerId);
    final res = await _client.post(
      Uri.parse('$baseUrl/api/vip/allow'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'partnerId': clean, 'allow': allow}),
    );
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    return data['success'] == true;
  }

  /// Rejects and removes a pending VIP access request.
  Future<bool> rejectRequest({
    required String requestId,
    required String partnerId,
  }) async {
    final clean = cleanPartnerId(partnerId);
    final res = await _client.post(
      Uri.parse('$baseUrl/api/vip/reject'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'requestId': requestId, 'partnerId': clean}),
    );
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    return data['success'] == true;
  }
}
