import 'dart:convert';

/// Represents a VIP promotional giveaway whose configuration can be serialized into a shareable URL.
class Giveaway {
  final String id;
  final String title;
  final String organizerId;
  final String organizerFio;
  final List<int> productIds;
  final int durationDays;
  final int endsAtMs;
  final bool requireShare;

  const Giveaway({
    required this.id,
    required this.title,
    required this.organizerId,
    required this.organizerFio,
    required this.productIds,
    required this.durationDays,
    required this.endsAtMs,
    this.requireShare = true,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'oid': organizerId,
        'ofio': organizerFio,
        'pids': productIds,
        'days': durationDays,
        'ends': endsAtMs,
        'share': requireShare,
      };

  factory Giveaway.fromJson(Map<String, dynamic> json) {
    final rawPids = json['pids'] as List? ?? const [];
    return Giveaway(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Розыгрыш INFINITY').toString(),
      organizerId: (json['oid'] ?? '').toString(),
      organizerFio: (json['ofio'] ?? '').toString(),
      productIds: rawPids
          .map((e) => int.tryParse(e.toString()))
          .whereType<int>()
          .toList(),
      durationDays: (json['days'] as num?)?.toInt() ?? 7,
      endsAtMs: (json['ends'] as num?)?.toInt() ??
          DateTime.now().add(const Duration(days: 7)).millisecondsSinceEpoch,
      requireShare: json['share'] != false,
    );
  }

  /// Encodes this giveaway into a URL-safe base64 payload.
  String toUrlPayload() {
    final bytes = utf8.encode(jsonEncode(toJson()));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  /// Decodes a giveaway from a URL-safe base64 payload, or returns `null` if invalid.
  static Giveaway? fromUrlPayload(String payload) {
    try {
      var normalized = payload.trim();
      while (normalized.length % 4 != 0) {
        normalized += '=';
      }
      final decoded = utf8.decode(base64Url.decode(normalized));
      final map = jsonDecode(decoded);
      if (map is Map<String, dynamic>) {
        return Giveaway.fromJson(map);
      }
    } catch (_) {}
    return null;
  }

  String toShareUrl() =>
      'https://sdfasdgasdfwe3.github.io/shop_app_data/#/giveaway/${toUrlPayload()}';
}
