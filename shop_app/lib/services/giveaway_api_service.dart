import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/giveaway.dart';

/// HTTP client for syncing VIP giveaways, link stats, and participants with `znam.space`.
class GiveawayApiService {
  final String baseUrl;
  final http.Client _client;

  GiveawayApiService({
    this.baseUrl = 'https://znam.space',
    http.Client? client,
  }) : _client = client ?? http.Client();

  /// Saves or updates a [giveaway] on the server. Returns `true` if accepted.
  Future<bool> saveGiveaway(Giveaway giveaway) async {
    try {
      final res = await _client
          .post(
            Uri.parse('$baseUrl/api/vip/giveaways'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(giveaway.toJson()),
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        return data is Map && data['success'] == true;
      }
    } catch (_) {}
    return false;
  }

  /// Fetches giveaways and stats for [partnerId], or `null` if server endpoint is unavailable.
  Future<List<Map<String, dynamic>>?> fetchPartnerGiveaways(
    String partnerId,
  ) async {
    try {
      final res = await _client
          .get(
            Uri.parse(
              '$baseUrl/api/vip/giveaways?partnerId=${Uri.encodeComponent(partnerId)}',
            ),
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        if (data is Map &&
            data['success'] == true &&
            data['giveaways'] is List) {
          return List<Map<String, dynamic>>.from(data['giveaways']);
        }
      }
    } catch (_) {}
    return null;
  }

  /// Fetches participants and stats for [giveawayId] (and records a link visit).
  Future<Map<String, dynamic>?> fetchGiveawayDetails(
    String giveawayId, {
    bool recordClick = true,
  }) async {
    try {
      final res = await _client
          .get(
            Uri.parse(
              '$baseUrl/api/vip/giveaways/${Uri.encodeComponent(giveawayId)}?click=${recordClick ? 1 : 0}',
            ),
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        if (data is Map<String, dynamic> && data['success'] == true) {
          return data;
        }
      }
    } catch (_) {}
    return null;
  }

  /// Registers a participant on the server. Returns the server response or `null` if unreachable.
  Future<Map<String, dynamic>?> joinGiveaway({
    required String giveawayId,
    required String firstName,
    required String lastName,
    String? platform,
  }) async {
    try {
      final res = await _client
          .post(
            Uri.parse(
              '$baseUrl/api/vip/giveaways/${Uri.encodeComponent(giveawayId)}/join',
            ),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'firstName': firstName,
              'lastName': lastName,
              'platform': ?platform,
            }),
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        if (data is Map<String, dynamic>) return data;
      }
    } catch (_) {}
    return null;
  }

  /// Deletes a giveaway on the server.
  Future<bool> deleteGiveaway(String giveawayId) async {
    try {
      final res = await _client
          .delete(
            Uri.parse(
              '$baseUrl/api/vip/giveaways/${Uri.encodeComponent(giveawayId)}',
            ),
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        return data is Map && data['success'] == true;
      }
    } catch (_) {}
    return false;
  }
}
