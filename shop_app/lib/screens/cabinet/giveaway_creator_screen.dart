import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models.dart';
import '../../models/giveaway.dart';
import '../../services/giveaway_api_service.dart';
import '../../state/app_controller.dart';
import '../../theme.dart';
import 'giveaway_public_screen.dart';

/// VIP screen for creating, editing, deleting, and viewing statistics of giveaways.
class GiveawayCreatorScreen extends StatefulWidget {
  final String partnerId;
  final String partnerFio;

  const GiveawayCreatorScreen({
    super.key,
    required this.partnerId,
    required this.partnerFio,
  });

  @override
  State<GiveawayCreatorScreen> createState() => _GiveawayCreatorScreenState();
}

class _GiveawayCreatorScreenState extends State<GiveawayCreatorScreen> {
  final _titleController = TextEditingController(
    text: 'Розыгрыш призов INFINITY',
  );
  final _searchController = TextEditingController();

  final Set<int> _selectedProductIds = {};
  String _selectedCategory = 'Все';
  String _searchQuery = '';
  int _durationDays = 7;
  bool _requireShare = true;
  String? _editingGiveawayId;
  List<Giveaway> _savedGiveaways = [];
  final GiveawayApiService _api = GiveawayApiService();

  @override
  void initState() {
    super.initState();
    _loadSavedGiveaways();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  String get _cleanId =>
      widget.partnerId.trim().isEmpty ? '5318' : widget.partnerId.trim();

  String get _storageKey => 'saved_vip_giveaways_$_cleanId';

  Future<void> _loadSavedGiveaways() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && mounted) {
        final list = jsonDecode(raw) as List;
        setState(() {
          _savedGiveaways = list
              .map(
                (e) => Giveaway.fromJson(Map<String, dynamic>.from(e as Map)),
              )
              .toList();
        });
      }
    } catch (_) {}

    final remoteList = await _api.fetchPartnerGiveaways(_cleanId);
    if (remoteList != null && mounted) {
      setState(() {
        _savedGiveaways = remoteList.map(Giveaway.fromJson).toList();
      });
    }
  }

  Future<void> _persistGiveaways() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(_savedGiveaways.map((g) => g.toJson()).toList()),
      );
    } catch (_) {}
  }

  Giveaway _buildGiveaway({String? existingId, int? existingEndsAtMs}) {
    final now = DateTime.now();
    final title = _titleController.text.trim().isEmpty
        ? 'Розыгрыш INFINITY'
        : _titleController.text.trim();
    return Giveaway(
      id: existingId ?? 'gw_${_cleanId}_${now.millisecondsSinceEpoch}',
      title: title,
      organizerId: _cleanId,
      organizerFio: widget.partnerFio,
      productIds: _selectedProductIds.toList(),
      durationDays: _durationDays,
      endsAtMs: existingEndsAtMs ??
          now.add(Duration(days: _durationDays)).millisecondsSinceEpoch,
      requireShare: _requireShare,
    );
  }

  bool _isDuplicateTitle(String title) {
    final normalized = title.trim().toLowerCase();
    return _savedGiveaways.any(
      (g) =>
          g.id != _editingGiveawayId &&
          g.title.trim().toLowerCase() == normalized,
    );
  }

  Future<Giveaway?> _saveOrUpdateGiveaway() async {
    final title = _titleController.text.trim().isEmpty
        ? 'Розыгрыш INFINITY'
        : _titleController.text.trim();

    if (_isDuplicateTitle(title)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.red,
          content: Text(
            'Розыгрыш с таким названием уже существует. Измените название или отредактируйте его в списке ниже.',
          ),
        ),
      );
      return null;
    }

    Giveaway? previous;
    if (_editingGiveawayId != null) {
      final idx = _savedGiveaways.indexWhere((g) => g.id == _editingGiveawayId);
      if (idx >= 0) previous = _savedGiveaways[idx];
    }

    final giveaway = _buildGiveaway(
      existingId: _editingGiveawayId,
      existingEndsAtMs: previous?.endsAtMs,
    );

    setState(() {
      _savedGiveaways.removeWhere((g) => g.id == giveaway.id);
      _savedGiveaways.insert(0, giveaway);
      _editingGiveawayId = null;
    });
    await _persistGiveaways();
    await _api.saveGiveaway(giveaway);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            previous != null
                ? 'Изменения в розыгрыше сохранены'
                : 'Розыгрыш создан и сохранён',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
    return giveaway;
  }

  void _startEditing(Giveaway gw) {
    setState(() {
      _editingGiveawayId = gw.id;
      _titleController.text = gw.title;
      _selectedProductIds
        ..clear()
        ..addAll(gw.productIds);
      _durationDays = gw.durationDays;
      _requireShare = gw.requireShare;
    });
  }

  void _cancelEditing() {
    setState(() {
      _editingGiveawayId = null;
      _titleController.text = 'Розыгрыш призов INFINITY';
      _selectedProductIds.clear();
      _durationDays = 7;
      _requireShare = true;
    });
  }

  Future<void> _deleteGiveaway(Giveaway gw) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить розыгрыш?'),
        content: Text('Удалить «${gw.title}» из списка?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() {
      _savedGiveaways.removeWhere((g) => g.id == gw.id);
      if (_editingGiveawayId == gw.id) _editingGiveawayId = null;
    });
    await _persistGiveaways();
    await _api.deleteGiveaway(gw.id);
  }

  Future<void> _showStatsModal(Giveaway gw) async {
    int clicks = 0;
    int shares = 0;
    List<Map<String, String>> participants = [];

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('giveaway_participants_${gw.id}');
      if (raw != null) {
        final list = jsonDecode(raw) as List;
        participants =
            list.map((e) => Map<String, String>.from(e as Map)).toList();
      }
    } catch (_) {}

    final remote = await _api.fetchGiveawayDetails(gw.id, recordClick: false);
    if (remote != null) {
      clicks = (remote['clicks'] as num?)?.toInt() ?? clicks;
      shares = (remote['shares'] as num?)?.toInt() ?? shares;
      if (remote['participants'] is List) {
        participants = (remote['participants'] as List)
            .map(
              (e) => Map<String, String>.from(
                (e as Map).map((k, v) => MapEntry(k.toString(), v.toString())),
              ),
            )
            .toList();
      }
    }

    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      gw.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildStatTile('Переходов', '$clicks', const Color(0xFF4F46E5)),
                  const SizedBox(width: 8),
                  _buildStatTile('Репостов', '$shares', const Color(0xFF7C3AED)),
                  const SizedBox(width: 8),
                  _buildStatTile(
                    'Билетов',
                    '${participants.length}',
                    const Color(0xFF10B981),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Персональная ссылка',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.getMutedSurfaceColor(ctx),
                  borderRadius: AppTheme.roundedMd,
                ),
                child: SelectableText(
                  gw.toShareUrl(),
                  style: const TextStyle(fontSize: 11.5, fontFamily: 'monospace'),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: gw.toShareUrl()));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Ссылка скопирована')),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('Скопировать'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => GiveawayPublicScreen(giveaway: gw),
                          ),
                        );
                      },
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: const Text('Открыть'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Участники (${participants.length})',
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              if (participants.isEmpty)
                Text(
                  'Участников пока нет (или сервер znam.space ещё не подключён к /api/vip/giveaways)',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.getTextSecondary(ctx),
                  ),
                )
              else
                ...participants.map(
                  (p) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Text(
                      p['ticket'] ?? '',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF4F46E5),
                      ),
                    ),
                    title: Text(
                      p['name'] ?? '',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: Text(
                      p['meta'] ?? '',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.getTextSecondary(ctx),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatTile(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: AppTheme.roundedMd,
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  void _toggleProduct(int id) {
    setState(() {
      if (_selectedProductIds.contains(id)) {
        _selectedProductIds.remove(id);
      } else {
        _selectedProductIds.add(id);
      }
    });
  }

  Future<void> _copyLink(Giveaway gw) async {
    await Clipboard.setData(ClipboardData(text: gw.toShareUrl()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Ссылка скопирована'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _shareLink(List<Product> products, Giveaway gw) async {
    final selected =
        products.where((p) => gw.productIds.contains(p.id)).toList();
    final prizeNames = selected.isEmpty
        ? 'призы INFINITY'
        : selected.map((p) => p.name).join(', ');
    await Share.share(
      '${gw.title}!\nРазыгрываем: $prizeNames.\nПереходите по ссылке и участвуйте: ${gw.toShareUrl()}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.maybeOf(context);
    final products = controller?.appData.products ?? <Product>[];
    final categories = <String>{
      'Все',
      ...products.map((p) => p.category).where((c) => c.trim().isNotEmpty),
    }.toList();

    final filtered = products.where((p) {
      final matchesCat =
          _selectedCategory == 'Все' || p.category == _selectedCategory;
      final matchesQuery = _searchQuery.isEmpty ||
          p.name.toLowerCase().contains(_searchQuery) ||
          p.category.toLowerCase().contains(_searchQuery);
      return matchesCat && matchesQuery;
    }).toList();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final previewGiveaway = _buildGiveaway(existingId: _editingGiveawayId);

    return Container(
      decoration: AppTheme.iceBackgroundDecoration(context),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            _editingGiveawayId != null
                ? 'Редактировать розыгрыш'
                : 'Создать розыгрыш',
          ),
          centerTitle: true,
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Organizer banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: AppTheme.cardDecoration(context),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.getMutedSurfaceColor(context),
                      borderRadius: AppTheme.roundedMd,
                    ),
                    child: Icon(
                      Icons.card_giftcard_rounded,
                      color: AppTheme.getTextPrimary(context),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Организатор розыгрыша',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.getTextSecondary(context),
                          ),
                        ),
                        Text(
                          widget.partnerFio.isNotEmpty
                              ? widget.partnerFio
                              : 'Партнер ID $_cleanId',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.getTextPrimary(context),
                          ),
                        ),
                        Text(
                          'ID номер: $_cleanId',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.getTextSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Title + settings
            Container(
              padding: const EdgeInsets.all(16),
              decoration: AppTheme.cardDecoration(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Название розыгрыша',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      hintText: 'Например, Розыгрыш «Баланс Инфинити»',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Срок проведения',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [3, 7, 14].map((days) {
                      final selected = _durationDays == days;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: days == 14 ? 0 : 8),
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: selected
                                  ? (isDark ? Colors.white : AppTheme.primary)
                                  : null,
                              foregroundColor: selected
                                  ? (isDark ? AppTheme.primary : Colors.white)
                                  : AppTheme.getTextPrimary(context),
                              minimumSize: const Size(0, 42),
                            ),
                            onPressed: () =>
                                setState(() => _durationDays = days),
                            child: Text('$days дн.'),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Обязательный репост товара',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'Участник делится карточкой товара в мессенджере перед получением билета',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.getTextSecondary(context),
                      ),
                    ),
                    value: _requireShare,
                    onChanged: (val) => setState(() => _requireShare = val),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Product selection
            Container(
              padding: const EdgeInsets.all(16),
              decoration: AppTheme.cardDecoration(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Призовые товары',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Выбрано: ${_selectedProductIds.length}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.getTextSecondary(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      hintText: 'Поиск товара...',
                      prefixIcon: Icon(Icons.search_rounded, size: 20),
                    ),
                    onChanged: (v) =>
                        setState(() => _searchQuery = v.trim().toLowerCase()),
                  ),
                  const SizedBox(height: 10),
                  if (categories.length > 1)
                    SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: categories.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (ctx, i) {
                          final cat = categories[i];
                          final active = _selectedCategory == cat;
                          return ChoiceChip(
                            label: Text(cat),
                            selected: active,
                            onSelected: (_) =>
                                setState(() => _selectedCategory = cat),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 10),
                  if (filtered.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Text(
                          products.isEmpty
                              ? 'Каталог ещё загружается'
                              : 'Товары не найдены',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.getTextSecondary(context),
                          ),
                        ),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 280),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (ctx, i) {
                          final product = filtered[i];
                          final selected =
                              _selectedProductIds.contains(product.id);
                          return CheckboxListTile(
                            value: selected,
                            onChanged: (_) => _toggleProduct(product.id),
                            dense: true,
                            shape: RoundedRectangleBorder(
                              borderRadius: AppTheme.roundedMd,
                              side: BorderSide(
                                color: AppTheme.getBorderColor(context),
                              ),
                            ),
                            title: Text(
                              product.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              '${product.category} · ${product.price} ₽',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppTheme.getTextSecondary(context),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Save / Create CTA
            Container(
              padding: const EdgeInsets.all(16),
              decoration: AppTheme.cardDecoration(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Персональная ссылка на розыгрыш',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.getMutedSurfaceColor(context),
                      borderRadius: AppTheme.roundedMd,
                    ),
                    child: SelectableText(
                      previewGiveaway.toShareUrl(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (_editingGiveawayId != null) ...[
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _cancelEditing,
                            child: const Text('Отмена'),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            await _saveOrUpdateGiveaway();
                          },
                          icon: Icon(
                            _editingGiveawayId != null
                                ? Icons.save_rounded
                                : Icons.add_circle_outline_rounded,
                            size: 18,
                          ),
                          label: Text(
                            _editingGiveawayId != null
                                ? 'Сохранить изменения'
                                : 'Создать розыгрыш',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Saved Giveaways List (Stats / Edit / Delete / Share)
            if (_savedGiveaways.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: AppTheme.cardDecoration(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Мои розыгрыши (${_savedGiveaways.length})',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ..._savedGiveaways.map(
                      (gw) => Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.getMutedSurfaceColor(context),
                          borderRadius: AppTheme.roundedMd,
                          border: Border.all(
                            color: AppTheme.getBorderColor(context),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              gw.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Товаров: ${gw.productIds.length} · Срок: ${gw.durationDays} дн.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppTheme.getTextSecondary(context),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                ActionChip(
                                  avatar: const Icon(
                                    Icons.bar_chart_rounded,
                                    size: 16,
                                  ),
                                  label: const Text('Статистика'),
                                  onPressed: () => _showStatsModal(gw),
                                ),
                                ActionChip(
                                  avatar: const Icon(
                                    Icons.edit_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Изменить'),
                                  onPressed: () => _startEditing(gw),
                                ),
                                ActionChip(
                                  avatar: const Icon(
                                    Icons.copy_rounded,
                                    size: 16,
                                  ),
                                  label: const Text('Ссылка'),
                                  onPressed: () => _copyLink(gw),
                                ),
                                ActionChip(
                                  avatar: const Icon(
                                    Icons.share_rounded,
                                    size: 16,
                                  ),
                                  label: const Text('Поделиться'),
                                  onPressed: () => _shareLink(products, gw),
                                ),
                                ActionChip(
                                  avatar: const Icon(
                                    Icons.delete_outline,
                                    size: 16,
                                    color: Colors.red,
                                  ),
                                  label: const Text(
                                    'Удалить',
                                    style: TextStyle(color: Colors.red),
                                  ),
                                  onPressed: () => _deleteGiveaway(gw),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
