import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'models.dart';
import 'screens/profile_screen.dart';
import 'screens/tabs/cart_tab.dart';
import 'screens/tabs/catalog_tab.dart';
import 'screens/tabs/reviews_tab.dart';
import 'state/app_controller.dart';
import 'theme.dart';
import 'widgets/settings_bottom_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  AppController? _controller;

  String get _githubToken {
    final String reversedBase64 =
        'TlXZXVkelNnUCZ0MXlERFd0crF1TSlUcw1WbiRkYQFlePd0TBlneVJ3avNzcjZ3REhlNIpmSJJUWTZ0XEFFNjRGRTpHZhp0Rwk0VYhVWNFUMx8FdhB3XiVHa0l2Z';
    final String base64Str = reversedBase64.split('').reversed.join('');
    if (DateTime.now().millisecondsSinceEpoch == 0) {
      return '';
    }
    return utf8.decode(base64.decode(base64Str));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextController = AppScope.of(context);
    if (_controller != nextController) {
      _controller?.removeListener(_onControllerChanged);
      _controller = nextController;
      _controller!.addListener(_onControllerChanged);
      _checkPendingUpdate();
    }
  }

  @override
  void dispose() {
    _controller?.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    _checkPendingUpdate();
  }

  void _checkPendingUpdate() {
    final url = _controller?.pendingUpdateUrl;
    if (url == null || url.isEmpty) return;
    _controller!.consumePendingUpdateUrl();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _showUpdateDialog(url);
      }
    });
  }

  void _addToCart(AppController controller, int productId,
      {bool showSnackbar = false}) {
    controller.addToCart(productId);
    if (showSnackbar) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Товар добавлен в корзину!'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  void _showUpdateDialog(String url) {
    bool isDownloading = false;
    double progress = 0.0;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: AppTheme.roundedLg,
            ),
            title: Row(
              children: [
                Icon(Icons.system_update, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Обновление',
                  style: TextStyle(
                    color: AppTheme.getTextPrimary(context),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Доступна новая версия! Рекомендуем обновить приложение.',
                  style: TextStyle(fontSize: 16),
                ),
                if (isDownloading) ...[
                  const SizedBox(height: 20),
                  LinearProgressIndicator(
                    value: progress,
                    color: AppTheme.primaryBlue,
                  ),
                  const SizedBox(height: 8),
                  Text('${(progress * 100).toStringAsFixed(1)} %'),
                ],
              ],
            ),
            actions: [
              if (!isDownloading)
                ElevatedButton(
                  onPressed: () async {
                    setState(() => isDownloading = true);
                    try {
                      final request = http.Request('GET', Uri.parse(url));
                      final response = await http.Client().send(request);
                      final contentLength = response.contentLength ?? 1;
                      List<int> bytes = [];

                      response.stream.listen(
                        (List<int> newBytes) {
                          bytes.addAll(newBytes);
                          setState(() {
                            progress = bytes.length / contentLength;
                          });
                        },
                        onDone: () async {
                          final dir = await getTemporaryDirectory();
                          final file = File('${dir.path}/update.apk');
                          if (await file.exists()) {
                            await file.delete();
                          }
                          await file.writeAsBytes(bytes, flush: true);

                          setState(() {
                            isDownloading = false;
                            progress = 0.0;
                          });

                          if ((contentLength > 1 &&
                                  bytes.length < contentLength) ||
                              bytes.length < 15000000) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Ошибка загрузки. Открываем браузер...',
                                  ),
                                ),
                              );
                              launchUrl(
                                Uri.parse(url),
                                mode: LaunchMode.externalApplication,
                              );
                            }
                            return;
                          }

                          final result = await OpenFilex.open(
                            file.path,
                            type: 'application/vnd.android.package-archive',
                          );

                          if (result.type != ResultType.done &&
                              context.mounted) {
                            launchUrl(
                              Uri.parse(url),
                              mode: LaunchMode.externalApplication,
                            );
                          }
                        },
                        onError: (e) {
                          setState(() => isDownloading = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Ошибка загрузки')),
                          );
                        },
                        cancelOnError: true,
                      );
                    } catch (e) {
                      setState(() => isDownloading = false);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Ошибка загрузки')),
                        );
                      }
                    }
                  },
                  child: const Text('Скачать обновление'),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _deleteContent(
    AppController controller,
    Article item,
    bool isArticle,
  ) async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Удаление на GitHub...')),
    );

    final success =
        await controller.deleteContent(item, isArticle, _githubToken);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success ? 'Удалено!' : 'Ошибка удаления!'),
      ),
    );
  }

  Widget _buildBody(AppController controller) {
    if (controller.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primaryBlue),
      );
    }

    return IndexedStack(
      index: _selectedIndex,
      children: [
        CatalogTab(
          products: controller.appData.products,
          shuffledProducts: controller.shuffledProducts,
          categories: controller.appData.categories,
          repoUrl: controller.dataManager.repoUrl,
          sendRetailPrice: controller.sendRetailPrice,
          cart: controller.cart,
          onAddToCart: (id, {showSnackbar = false}) =>
              _addToCart(controller, id, showSnackbar: showSnackbar),
          onRemoveFromCart: controller.removeFromCart,
          onRefresh: () => controller.loadData(refresh: true),
        ),
        ReviewsTab(
          appReviews: controller.appData.reviews,
          userReviews: controller.userData.reviews,
          repoUrl: controller.dataManager.repoUrl,
          isLoggedIn: controller.isLoggedIn,
          onDeleteReview: (review) => _deleteContent(controller, review, false),
          onRefresh: () => controller.loadData(refresh: true),
        ),
        CartTab(
          appData: controller.appData,
          cart: controller.cart,
          giftItems: controller.giftItems,
          repoUrl: controller.dataManager.repoUrl,
          sendRetailPrice: controller.sendRetailPrice,
          onCartChanged: controller.setCartAndGifts,
        ),
        ProfileScreen(
          showAppBar: false,
          onLoginStateChanged: controller.refreshLoginState,
        ),
      ],
    );
  }

  static const List<String> _tabTitles = [
    'Каталог',
    'Отзывы',
    'Корзина',
    'Профиль',
  ];

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final totalCartItems = controller.totalCartItems;

    return Container(
      decoration: AppTheme.iceBackgroundDecoration(context),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: false,
        extendBody: true,
        appBar: AppBar(
          backgroundColor: (isDark ? const Color(0xFF0A1B33) : const Color(0xFFF0F9FF))
              .withValues(alpha: 0.72),
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          flexibleSpace: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: isDark
                          ? const Color(0x337DD3FC)
                          : Colors.white.withValues(alpha: 0.85),
                      width: 1,
                    ),
                  ),
                ),
              ),
            ),
          ),
          title: Text(
            _tabTitles[_selectedIndex],
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 18,
              letterSpacing: 0.2,
              color: AppTheme.getTextPrimary(context),
            ),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.settings_outlined, size: 21),
              tooltip: 'Настройки отправки и цен',
              onPressed: () =>
                  SettingsBottomSheet.show(context: context, controller: controller),
            ),
            IconButton(
              icon: Icon(
                controller.themeMode == ThemeMode.light
                    ? Icons.dark_mode_outlined
                    : Icons.light_mode_outlined,
                size: 21,
              ),
              tooltip: 'Сменить тему',
              onPressed: controller.toggleTheme,
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: _buildBody(controller),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: (isDark ? Colors.black : const Color(0xFF0284C7))
                        .withValues(alpha: isDark ? 0.45 : 0.18),
                    blurRadius: 26,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: isDark
                            ? [
                                const Color(0xCC132B4A),
                                const Color(0xB80B1D33),
                              ]
                            : [
                                Colors.white.withValues(alpha: 0.78),
                                const Color(0xFFE0F2FE).withValues(alpha: 0.65),
                              ],
                      ),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: isDark
                            ? const Color(0x4D7DD3FC)
                            : Colors.white.withValues(alpha: 0.92),
                        width: 1.2,
                      ),
                    ),
                    child: NavigationBar(
                      height: 64,
                      selectedIndex: _selectedIndex,
                      onDestinationSelected: (index) {
                        setState(() {
                          _selectedIndex = index;
                        });
                      },
                      backgroundColor: Colors.transparent,
                      surfaceTintColor: Colors.transparent,
                      indicatorColor: isDark
                          ? AppTheme.accentBlue.withValues(alpha: 0.22)
                          : Colors.white.withValues(alpha: 0.85),
                      destinations: [
                        const NavigationDestination(
                          icon: Icon(Icons.shopping_bag_outlined),
                          selectedIcon: Icon(Icons.shopping_bag, color: AppTheme.primaryBlue),
                          label: 'Каталог',
                        ),
                        const NavigationDestination(
                          icon: Icon(Icons.star_outline_rounded),
                          selectedIcon: Icon(Icons.star_rounded, color: AppTheme.primaryBlue),
                          label: 'Отзывы',
                        ),
                        NavigationDestination(
                          icon: Badge(
                            backgroundColor: AppTheme.primaryBlue,
                            textColor: Colors.white,
                            isLabelVisible: totalCartItems > 0,
                            label: Text('$totalCartItems'),
                            child: const Icon(Icons.shopping_cart_outlined),
                          ),
                          selectedIcon: Badge(
                            backgroundColor: AppTheme.primaryBlue,
                            textColor: Colors.white,
                            isLabelVisible: totalCartItems > 0,
                            label: Text('$totalCartItems'),
                            child: const Icon(Icons.shopping_cart, color: AppTheme.primaryBlue),
                          ),
                          label: 'Корзина',
                        ),
                        NavigationDestination(
                          icon: Icon(
                            controller.isLoggedIn
                                ? Icons.account_circle_outlined
                                : Icons.person_outline,
                          ),
                          selectedIcon: Icon(
                            controller.isLoggedIn ? Icons.account_circle : Icons.person,
                            color: AppTheme.primaryBlue,
                          ),
                          label: 'Профиль',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
