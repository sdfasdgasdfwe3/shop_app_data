import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../services/analytics_service.dart';
import '../../../services/vip_api_service.dart';
import '../../../theme.dart';

/// Admin modal for reviewing VIP access requests and managing allowed partner IDs.
class VipAdminPanelModal extends StatefulWidget {
  final String apiBaseUrl;
  final String currentUserId;
  final VoidCallback onAccessChanged;

  const VipAdminPanelModal({
    super.key,
    required this.apiBaseUrl,
    required this.currentUserId,
    required this.onAccessChanged,
  });

  @override
  State<VipAdminPanelModal> createState() => _VipAdminPanelModalState();
}

class _VipAdminPanelModalState extends State<VipAdminPanelModal>
    with SingleTickerProviderStateMixin {
  late TabController _adminTabController;
  late final VipApiService _api;
  late final AnalyticsService _analytics;
  bool _isLoading = true;
  List<dynamic> _requests = [];
  List<dynamic> _allowedIds = [];
  int _visitsToday = 0;
  int _uniqueIdsToday = 0;
  List<Map<String, dynamic>> _recentVisits = [];
  bool _statsAvailable = true;
  final _addIdController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _api = VipApiService(baseUrl: widget.apiBaseUrl);
    _analytics = AnalyticsService(baseUrl: widget.apiBaseUrl);
    _adminTabController = TabController(length: 3, vsync: this);
    _loadAdminData();
  }

  @override
  void dispose() {
    _adminTabController.dispose();
    _addIdController.dispose();
    super.dispose();
  }

  Future<void> _loadAdminData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _api.loadAdminRequests(),
        _analytics.fetchVisitStats(),
      ]);
      final data = results[0];
      final stats = results[1];
      if (!mounted) return;
      setState(() {
        if (data != null) {
          final List rawRequests = data['requests'] ?? [];
          final List rawAllowed = data['allowedIds'] ?? [];
          final allowedList = rawAllowed.map((e) => e.toString()).toList();
          _allowedIds = allowedList;
          _requests = rawRequests.where((r) {
            final st = (r['status'] ?? 'pending').toString();
            final pid = (r['partnerId'] ?? '').toString().trim();
            return st == 'pending' && !allowedList.contains(pid);
          }).toList();
        }
        if (stats != null) {
          _statsAvailable = true;
          _visitsToday = (stats['visitsToday'] as num?)?.toInt() ?? 0;
          _uniqueIdsToday = (stats['uniqueIdsToday'] as num?)?.toInt() ?? 0;
          _recentVisits = List<Map<String, dynamic>>.from(
            stats['recent'] ?? const [],
          );
        } else {
          _statsAvailable = false;
        }
        _isLoading = false;
      });
      return;
    } catch (_) {}
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _allowId(String partnerId) async {
    final clean = VipApiService.cleanPartnerId(partnerId);
    if (clean.isEmpty) return;
    try {
      final ok = await _api.setPartnerAccess(partnerId: clean, allow: true);
      if (!mounted) return;
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.green,
            content: Text('Доступ для ID $clean успешно предоставлен!'),
          ),
        );
        setState(() {
          _requests.removeWhere(
            (r) => (r['partnerId'] ?? '').toString().trim() == clean,
          );
          if (!_allowedIds.contains(clean)) _allowedIds.add(clean);
        });
        _loadAdminData();
        widget.onAccessChanged();
      }
    } catch (_) {}
  }

  Future<void> _revokeId(String partnerId) async {
    final clean = VipApiService.cleanPartnerId(partnerId);
    if (clean.isEmpty) return;
    try {
      final ok = await _api.setPartnerAccess(partnerId: clean, allow: false);
      if (!mounted) return;
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Доступ для ID $clean отозван')),
        );
        setState(() {
          _allowedIds.remove(clean);
        });
        _loadAdminData();
        widget.onAccessChanged();
      }
    } catch (_) {}
  }

  Future<void> _rejectRequest(String requestId, String partnerId) async {
    final clean = VipApiService.cleanPartnerId(partnerId);
    try {
      final ok = await _api.rejectRequest(
        requestId: requestId,
        partnerId: clean,
      );
      if (!mounted) return;
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Заявка ID $clean отклонена и удалена')),
        );
        setState(() {
          _requests.removeWhere(
            (r) =>
                (r['id'] ?? '').toString() == requestId ||
                (r['partnerId'] ?? '').toString().trim() == clean,
          );
        });
        _loadAdminData();
        widget.onAccessChanged();
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppTheme.radiusXl),
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: const BoxDecoration(
              color: Color(0xFF0F172A),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                const Icon(Icons.shield_rounded, color: Colors.amber, size: 24),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Панель администратора',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Управление VIP-доступом и заявками',
                        style: TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon:
                      const Icon(Icons.refresh, color: Colors.white70, size: 20),
                  onPressed: _loadAdminData,
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Container(
            color: Theme.of(context).cardColor,
            child: TabBar(
              controller: _adminTabController,
              labelColor: Theme.of(context).colorScheme.primary,
              indicatorColor: Theme.of(context).colorScheme.primary,
              tabs: [
                Tab(text: 'Заявки (${_requests.length})'),
                Tab(text: 'ID (${_allowedIds.length})'),
                const Tab(text: 'Посещения'),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    controller: _adminTabController,
                    children: [
                      _buildRequestsList(),
                      _buildAllowedList(),
                      _buildVisitsList(),
                    ],
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.grey.shade100,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Веб-панель:',
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.open_in_new, size: 14),
                  label: const Text(
                    'https://znam.space/vip-admin',
                    style: TextStyle(fontSize: 12),
                  ),
                  onPressed: () {
                    launchUrl(
                      Uri.parse('https://znam.space/vip-admin'),
                      mode: LaunchMode.externalApplication,
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRequestsList() {
    if (_requests.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.inbox_outlined, size: 48, color: Colors.grey),
              SizedBox(height: 8),
              Text(
                'Нет заявок, ожидающих решения',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              Text(
                'Когда партнер отправит запрос на подключение, он появится здесь.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final sorted = _requests.reversed.toList();

    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: sorted.length,
      itemBuilder: (ctx, i) {
        final r = sorted[i];
        final id = (r['partnerId'] ?? '').toString();
        final fio = (r['fio'] ?? '').toString();
        final phone = (r['phone'] ?? '').toString();
        final comment = (r['comment'] ?? '').toString();

        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'ID партнера: $id',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.amber.shade300),
                      ),
                      child: Text(
                        'ОЖИДАЕТ РЕШЕНИЯ',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                          color: Colors.amber.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
                if (fio.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'ФИО: $fio',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ],
                if (phone.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Телефон: $phone',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
                if (comment.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      comment,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.check, size: 16),
                        label: const Text(
                          'Одобрить доступ',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: () => _allowId(id),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFEF4444),
                        side: const BorderSide(color: Color(0xFFFCA5A5)),
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () =>
                          _rejectRequest((r['id'] ?? '').toString(), id),
                      child: const Text(
                        'Отклонить',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAllowedList() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Добавить ID партнера вручную',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _addIdController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          hintText: 'Номер ID (например, 4)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E3A8A),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () {
                        final val = _addIdController.text.trim();
                        if (val.isNotEmpty) {
                          _allowId(val);
                          _addIdController.clear();
                        }
                      },
                      child: const Text(
                        'Добавить',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Активные разрешенные ID:',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: Color(0xFF475569),
          ),
        ),
        const SizedBox(height: 8),
        if (_allowedIds.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF27272A)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            child: Text(
              'Список пуст. Доступ к VIP-разделу сейчас закрыт для всех партнеров.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFFA1A1AA)
                    : const Color(0xFF64748B),
                fontSize: 13,
              ),
            ),
          )
        else
          ..._allowedIds.map(
            (id) => Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFFEF3C7),
                  child: Icon(Icons.verified, color: Colors.amber, size: 20),
                ),
                title: Text(
                  'ID: $id',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  tooltip: 'Отозвать доступ',
                  onPressed: () => _revokeId(id.toString()),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildVisitsList() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Row(
          children: [
            Expanded(
              child: Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Визитов сегодня',
                        style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$_visitsToday',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Уникальных ID',
                        style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$_uniqueIdsToday',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (!_statsAvailable)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: const Text(
              'Статистика пока недоступна: на сервере znam.space нужно подключить /api/analytics/visit и /api/analytics/stats.',
              style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
            ),
          )
        else if (_recentVisits.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: Text(
                'За сегодня пока нет зафиксированных входов',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
            ),
          )
        else
          ..._recentVisits.map((v) {
            final pid = (v['partnerId'] ?? 'Гость').toString();
            final fio = (v['partnerFio'] ?? '').toString();
            final platform = (v['platform'] ?? '').toString();
            final count = (v['count'] ?? 1).toString();
            final lastAt = (v['lastAt'] ?? '').toString();
            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFEEF2FF),
                  child: Icon(Icons.person_outline, color: Color(0xFF4F46E5), size: 20),
                ),
                title: Text(
                  fio.isNotEmpty ? '$fio (ID: $pid)' : 'ID: $pid',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Платформа: $platform · Входов: $count${lastAt.isNotEmpty ? ' · $lastAt' : ''}',
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                ),
              ),
            );
          }),
      ],
    );
  }
}
