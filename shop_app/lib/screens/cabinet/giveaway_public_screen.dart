import 'dart:async';
import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models.dart';
import '../../models/giveaway.dart';
import '../../product_detail_screen.dart';
import '../../services/giveaway_api_service.dart';
import '../../state/app_controller.dart';
import '../../theme.dart';

/// Public giveaway landing page opened from a VIP partner's shareable link.
class GiveawayPublicScreen extends StatefulWidget {
  final Giveaway giveaway;

  const GiveawayPublicScreen({super.key, required this.giveaway});

  @override
  State<GiveawayPublicScreen> createState() => _GiveawayPublicScreenState();
}

class _GiveawayPublicScreenState extends State<GiveawayPublicScreen> {
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();

  late Timer _countdownTimer;
  Duration _remaining = Duration.zero;
  bool _hasShared = false;
  String? _sharedPlatform;
  String? _joinFeedback;
  bool _joinError = false;
  List<Map<String, String>> _participants = [];
  final GiveawayApiService _api = GiveawayApiService();

  @override
  void initState() {
    super.initState();
    _hasShared = !widget.giveaway.requireShare;
    _updateRemaining();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) _updateRemaining();
    });
    _loadParticipants();
  }

  @override
  void dispose() {
    _countdownTimer.cancel();
    _firstNameController.dispose();
    _lastNameController.dispose();
    super.dispose();
  }

  void _updateRemaining() {
    final diffMs =
        widget.giveaway.endsAtMs - DateTime.now().millisecondsSinceEpoch;
    setState(() {
      _remaining =
          diffMs > 0 ? Duration(milliseconds: diffMs) : Duration.zero;
    });
  }

  Future<void> _loadParticipants() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('giveaway_participants_${widget.giveaway.id}');
      if (raw != null && mounted) {
        final list = jsonDecode(raw) as List;
        setState(() {
          _participants =
              list.map((e) => Map<String, String>.from(e as Map)).toList();
        });
      }
    } catch (_) {}

    final remote = await _api.fetchGiveawayDetails(widget.giveaway.id);
    if (remote != null && remote['participants'] is List && mounted) {
      final list = remote['participants'] as List;
      setState(() {
        _participants = list
            .map((e) => Map<String, String>.from(
                  (e as Map).map((k, v) => MapEntry(k.toString(), v.toString())),
                ))
            .toList();
      });
    }
  }

  Future<void> _saveParticipants() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'giveaway_participants_${widget.giveaway.id}',
        jsonEncode(_participants),
      );
    } catch (_) {}
  }

  String _shareText(List<Product> prizes) {
    final prizeNames = prizes.isEmpty
        ? 'призы INFINITY'
        : prizes.map((p) => '${p.name} (${p.price} ₽)').join(', ');
    return '${widget.giveaway.title}! Разыгрываем: $prizeNames. '
        'Присоединяйся по ссылке: ${widget.giveaway.toShareUrl()}';
  }

  Future<void> _performShare(String platform, List<Product> prizes) async {
    final text = _shareText(prizes);
    await Clipboard.setData(ClipboardData(text: text));

    Uri? targetUri;
    final encodedText = Uri.encodeComponent(text);
    final encodedUrl = Uri.encodeComponent(widget.giveaway.toShareUrl());
    if (platform == 'Telegram') {
      targetUri = Uri.parse('https://t.me/share/url?url=$encodedUrl&text=$encodedText');
    } else if (platform == 'WhatsApp') {
      targetUri = Uri.parse('https://wa.me/?text=$encodedText');
    } else if (platform == 'VK') {
      targetUri = Uri.parse('https://vk.com/share.php?url=$encodedUrl&title=$encodedText');
    }

    if (targetUri != null) {
      try {
        await launchUrl(targetUri, mode: LaunchMode.externalApplication);
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        _hasShared = true;
        _sharedPlatform = platform;
      });
    }
  }

  Future<void> _joinGiveaway() async {
    if (widget.giveaway.requireShare && !_hasShared) return;
    final first = _firstNameController.text.trim();
    final last = _lastNameController.text.trim();
    if (first.isEmpty || last.isEmpty) {
      setState(() {
        _joinError = true;
        _joinFeedback = 'Укажите и имя, и фамилию';
      });
      return;
    }

    final remoteRes = await _api.joinGiveaway(
      giveawayId: widget.giveaway.id,
      firstName: first,
      lastName: last,
      platform: _sharedPlatform,
    );

    final ticket = (remoteRes?['ticket']?.toString().isNotEmpty == true)
        ? remoteRes!['ticket'].toString()
        : '#${(_participants.length + 1).toString().padLeft(3, '0')}';
    final via = _sharedPlatform != null ? ' · $_sharedPlatform' : '';
    if (!mounted) return;
    setState(() {
      _participants.insert(0, {
        'ticket': ticket,
        'name': '$first $last',
        'meta': 'только что$via',
      });
      _firstNameController.clear();
      _lastNameController.clear();
      _joinError = false;
      _joinFeedback = 'Участие подтверждено! Ваш билет: $ticket';
    });
    await _saveParticipants();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.maybeOf(context);
    final allProducts = controller?.appData.products ?? <Product>[];
    final repoUrl = controller?.dataManager.repoUrl ??
        'https://raw.githubusercontent.com/sdfasdgasdfwe3/shop_app_data/main';

    final prizes = allProducts
        .where((p) => widget.giveaway.productIds.contains(p.id))
        .toList();

    final days = _remaining.inDays.toString().padLeft(2, '0');
    final hours = (_remaining.inHours % 24).toString().padLeft(2, '0');
    final mins = (_remaining.inMinutes % 60).toString().padLeft(2, '0');
    final secs = (_remaining.inSeconds % 60).toString().padLeft(2, '0');

    final unlocked = !widget.giveaway.requireShare || _hasShared;

    return Container(
      decoration: AppTheme.iceBackgroundDecoration(context),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Vibrant Hero: Organizer + Title + Countdown
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF4F46E5),
                      Color(0xFF7C3AED),
                      Color(0xFFEC4899),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: AppTheme.roundedLg,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF4F46E5).withValues(alpha: 0.28),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ОРГАНИЗАТОР РОЗЫГРЫША',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                  color: Colors.white.withValues(alpha: 0.82),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                widget.giveaway.organizerFio.isNotEmpty
                                    ? widget.giveaway.organizerFio
                                    : 'Партнер INFINITY',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                'ID номер: ${widget.giveaway.organizerId}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white.withValues(alpha: 0.88),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFBBF24),
                            borderRadius: AppTheme.roundedPill,
                          ),
                          child: const Text(
                            'VIP',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF1E1B4B),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Divider(
                      height: 24,
                      color: Colors.white.withValues(alpha: 0.22),
                    ),
                    Text(
                      widget.giveaway.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'До подведения итогов осталось',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.86),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildCountdownTile(days, 'дней'),
                        const SizedBox(width: 8),
                        _buildCountdownTile(hours, 'часов'),
                        const SizedBox(width: 8),
                        _buildCountdownTile(mins, 'минут'),
                        const SizedBox(width: 8),
                        _buildCountdownTile(secs, 'секунд'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Prizes section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'РАЗЫГРЫВАЕМЫЕ ТОВАРЫ',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF7C3AED),
                      letterSpacing: 0.5,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF7C3AED).withValues(alpha: 0.12),
                      borderRadius: AppTheme.roundedPill,
                    ),
                    child: Text(
                      '${prizes.length} шт.',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF7C3AED),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (prizes.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppTheme.cardDecoration(context),
                  child: const Text(
                    'Призовые товары из каталога INFINITY',
                    textAlign: TextAlign.center,
                  ),
                )
              else
                ...prizes.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final product = entry.value;
                  final imageUrl = product.image.isNotEmpty
                      ? '$repoUrl/images/${product.image}'
                      : '';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      decoration: AppTheme.cardDecoration(context),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            height: 240,
                            color: Colors.white,
                            padding: const EdgeInsets.all(14),
                            child: imageUrl.isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: imageUrl,
                                    fit: BoxFit.contain,
                                    errorWidget: (_, _, _) => const Center(
                                      child: Icon(
                                        Icons.inventory_2_outlined,
                                        size: 40,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  )
                                : const Center(
                                    child: Icon(
                                      Icons.inventory_2_outlined,
                                      size: 40,
                                      color: Colors.grey,
                                    ),
                                  ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF59E0B)
                                            .withValues(alpha: 0.16),
                                        borderRadius: AppTheme.roundedPill,
                                      ),
                                      child: Text(
                                        'Приз №${idx + 1} · ${product.category}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFFD97706),
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF10B981),
                                        borderRadius: AppTheme.roundedPill,
                                      ),
                                      child: Text(
                                        '${product.price} ₽',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  product.name,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  product.description
                                      .replaceAll(RegExp(r'\s+'), ' ')
                                      .trim(),
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppTheme.getTextSecondary(context),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextButton(
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    foregroundColor: const Color(0xFF4F46E5),
                                  ),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ProductDetailScreen(
                                          product: product,
                                          repoUrl: repoUrl,
                                          allProducts: allProducts,
                                          getCartQuantity: (id) =>
                                              controller?.getCartQuantity(id) ??
                                              0,
                                          onIncrement: (id) {
                                            controller?.addToCart(id);
                                          },
                                          onDecrement: (id) {
                                            controller?.removeFromCart(id);
                                          },
                                        ),
                                      ),
                                    );
                                  },
                                  child: const Text('Подробнее о товаре ↗'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),

              const SizedBox(height: 6),

              // 2-step participation
              Container(
                padding: const EdgeInsets.all(16),
                decoration: AppTheme.cardDecoration(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Условия участия',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          unlocked ? 'Шаг 2 из 2 · Доступно' : 'Шаг 1 из 2',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: unlocked
                                ? const Color(0xFF10B981)
                                : const Color(0xFFD97706),
                          ),
                        ),
                      ],
                    ),
                    if (widget.giveaway.requireShare) ...[
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            '1. Отправьте товар и ссылку в соцсеть',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (_hasShared)
                            const Text(
                              'Выполнено ✓',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF10B981),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildShareBtn(
                            'Telegram',
                            const Color(0xFF229ED9),
                            () => _performShare('Telegram', prizes),
                          ),
                          _buildShareBtn(
                            'WhatsApp',
                            const Color(0xFF25D366),
                            () => _performShare('WhatsApp', prizes),
                          ),
                          _buildShareBtn(
                            'MAX',
                            const Color(0xFF7C3AED),
                            () => _performShare('MAX', prizes),
                          ),
                          _buildShareBtn(
                            'VK / Пост',
                            const Color(0xFF0077FF),
                            () => _performShare('VK', prizes),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 14),
                    Opacity(
                      opacity: unlocked ? 1.0 : 0.45,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            widget.giveaway.requireShare
                                ? '2. Введите имя и фамилию для билета'
                                : 'Введите имя и фамилию для участия',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _firstNameController,
                                  enabled: unlocked,
                                  decoration: const InputDecoration(
                                    hintText: 'Имя',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _lastNameController,
                                  enabled: unlocked,
                                  decoration: const InputDecoration(
                                    hintText: 'Фамилия',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF4F46E5),
                              foregroundColor: Colors.white,
                            ),
                            onPressed: unlocked ? _joinGiveaway : null,
                            child: const Text('Участвовать'),
                          ),
                          if (_joinFeedback != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _joinFeedback!,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: _joinError
                                    ? AppTheme.error
                                    : const Color(0xFF10B981),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Participants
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
                          'Участники',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${_participants.length} чел.',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF4F46E5),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (_participants.isEmpty)
                      Text(
                        'Пока нет участников — станьте первым!',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.getTextSecondary(context),
                        ),
                      )
                    else
                      ..._participants.map(
                        (p) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF4F46E5)
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      p['ticket'] ?? '',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF4F46E5),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    p['name'] ?? '',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                p['meta'] ?? '',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: AppTheme.getTextSecondary(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: TextButton(
                  onPressed: () {
                    Navigator.of(context).pushReplacementNamed('/');
                  },
                  child: const Text('Перейти в каталог INFINITY'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCountdownTile(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: AppTheme.roundedMd,
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShareBtn(String label, Color color, VoidCallback onTap) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        minimumSize: const Size(120, 40),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ),
      onPressed: onTap,
      child: Text(label),
    );
  }
}
