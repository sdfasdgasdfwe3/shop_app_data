import 'dart:convert';
import 'package:http/http.dart' as http;

/// HTTP client for partner cabinet authentication, stats, and registration APIs.
class CabinetApiService {
  final String baseUrl;
  final http.Client _client;

  CabinetApiService({
    this.baseUrl = 'https://znam.space',
    http.Client? client,
  }) : _client = client ?? http.Client();

  /// Fetches refreshed cabinet stats and profile fields for [user].
  Future<Map<String, dynamic>?> fetchCabinetStats(
    Map<String, dynamic> user,
  ) async {
    final ticket = user['ticket'] ?? user['partnersTicket'] ?? '';
    final guid = user['partnersGuid'] ?? '';
    final utckt = user['usersTicket'] ?? user['utckt'] ?? '';
    final login =
        user['login'] ?? user['email'] ?? user['partnerId'] ?? '';
    final password = user['password'] ?? '';

    final url = Uri.parse(
      '$baseUrl/api/cabinet?ticket=$ticket&guid=$guid&utckt=$utckt'
      '&login=${Uri.encodeComponent(login.toString())}'
      '&password=${Uri.encodeComponent(password.toString())}',
    );
    final response =
        await _client.get(url).timeout(const Duration(seconds: 25));
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data is Map<String, dynamic> && data['success'] == true) {
      return data;
    }
    return null;
  }

  /// Authenticates a partner using [username] and [password].
  Future<Map<String, dynamic>> login(String username, String password) async {
    final response = await _client
        .post(
          Uri.parse('$baseUrl/api/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'username': username,
            'password': password,
          }),
        )
        .timeout(const Duration(seconds: 40));

    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data['success'] == true && data['user'] != null) {
      final userData = Map<String, dynamic>.from(data['user']);
      userData['password'] = password;
      return userData;
    }
    throw Exception(data['error'] ?? 'Неверный логин или пароль');
  }

  /// Starts a temporary-email registration session.
  Future<Map<String, dynamic>> createRegistrationSession() async {
    final response = await _client
        .get(Uri.parse('$baseUrl/api/session'))
        .timeout(const Duration(seconds: 200));

    final data = jsonDecode(response.body);
    if (data['success'] == true) {
      return Map<String, dynamic>.from(data);
    }
    throw Exception(
      data['error'] ?? 'Не удалось получить код на временную почту',
    );
  }

  /// Looks up a sponsor by [query] and optional [sessionId].
  Future<Map<String, dynamic>> checkSponsor(
    String query, {
    String? sessionId,
  }) async {
    final sessParam = sessionId != null ? '&sessionId=$sessionId' : '';
    final response = await _client
        .get(
          Uri.parse(
            '$baseUrl/api/sponsor?sid=${Uri.encodeComponent(query)}$sessParam',
          ),
        )
        .timeout(const Duration(seconds: 10));

    return Map<String, dynamic>.from(
      jsonDecode(utf8.decode(response.bodyBytes)),
    );
  }

  /// Requests a fresh captcha image for [sessionId].
  Future<String?> reloadCaptcha(String sessionId) async {
    final response = await _client
        .get(Uri.parse('$baseUrl/api/captcha?sessionId=$sessionId'))
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);
    if (data['success'] == true && data['captcha'] != null) {
      return data['captcha'].toString();
    }
    return null;
  }

  /// Submits the partner registration [payload] and returns the raw response map.
  Future<Map<String, dynamic>> register(Map<String, dynamic> payload) async {
    final response = await _client
        .post(
          Uri.parse('$baseUrl/api/register'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 30));

    return Map<String, dynamic>.from(jsonDecode(response.body));
  }
}
