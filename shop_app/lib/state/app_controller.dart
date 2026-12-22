import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data_manager.dart';
import '../models.dart';
import '../services/analytics_service.dart';

/// Centralized application state for theme, settings, catalog data, and cart.
class AppController extends ChangeNotifier {
  static const int currentAppVersion = 20;

  final DataManager dataManager;

  AppController({DataManager? dataManager})
      : dataManager = dataManager ?? DataManager();

  ThemeMode _themeMode = ThemeMode.light;
  ThemeMode get themeMode => _themeMode;

  AppData _appData = AppData(
    products: [],
    articles: [],
    categories: [],
    reviews: [],
  );
  AppData get appData => _appData;

  UserData _userData = UserData(articles: [], reviews: []);
  UserData get userData => _userData;

  List<Product> _shuffledProducts = [];
  List<Product> get shuffledProducts => _shuffledProducts;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  Map<String, int> _cart = {};
  Map<String, int> get cart => Map.unmodifiable(_cart);

  Map<String, int> _giftItems = {};
  Map<String, int> get giftItems => Map.unmodifiable(_giftItems);

  int get totalCartItems =>
      _cart.values.fold(0, (sum, item) => sum + item) +
      _giftItems.values.fold(0, (sum, item) => sum + item);

  bool _hidePricePoints = false;
  bool get hidePricePoints => _hidePricePoints;

  bool _sendRetailPrice = false;
  bool get sendRetailPrice => _sendRetailPrice;

  bool _isLoggedIn = false;
  bool get isLoggedIn => _isLoggedIn;

  bool _updateDialogShown = false;
  String? _pendingUpdateUrl;
  String? get pendingUpdateUrl => _pendingUpdateUrl;

  bool _initialized = false;

  /// Loads persisted preferences and local/remote catalog data.
  Future<void> init({bool syncRemote = true}) async {
    if (_initialized) return;
    _initialized = true;

    await Future.wait([
      _loadThemeMode(),
      refreshLoginState(),
      _loadSettings(),
      _loadCart(),
    ]);

    if (syncRemote) {
      AnalyticsService().trackVisit(event: 'app_open');
    }

    await loadData(syncRemote: syncRemote);
  }

  /// Seeds in-memory state for tests without hitting disk or network.
  @visibleForTesting
  void seedForTest({
    AppData? appData,
    UserData? userData,
    Map<String, int>? cart,
    Map<String, int>? giftItems,
    bool? hidePricePoints,
    bool? sendRetailPrice,
    bool? isLoggedIn,
    ThemeMode? themeMode,
    bool isLoading = false,
  }) {
    _initialized = true;
    if (appData != null) {
      _appData = appData;
      _shuffledProducts = List.from(appData.products);
    }
    if (userData != null) _userData = userData;
    if (cart != null) _cart = Map.from(cart);
    if (giftItems != null) _giftItems = Map.from(giftItems);
    if (hidePricePoints != null) _hidePricePoints = hidePricePoints;
    if (sendRetailPrice != null) _sendRetailPrice = sendRetailPrice;
    if (isLoggedIn != null) _isLoggedIn = isLoggedIn;
    if (themeMode != null) _themeMode = themeMode;
    _isLoading = isLoading;
    notifyListeners();
  }

  Future<void> _loadThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('theme_mode');
      if (saved == 'dark') {
        _themeMode = ThemeMode.dark;
      } else if (saved == 'light') {
        _themeMode = ThemeMode.light;
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Ошибка загрузки темы: $e');
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'theme_mode',
        mode == ThemeMode.dark ? 'dark' : 'light',
      );
    } catch (e) {
      debugPrint('Ошибка сохранения темы: $e');
    }
  }

  Future<void> toggleTheme() async {
    await setThemeMode(
      _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light,
    );
  }

  Future<void> refreshLoginState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedUser = prefs.getString('saved_auth_user');
      final nextLoggedIn = savedUser != null && savedUser.isNotEmpty;
      if (_isLoggedIn != nextLoggedIn) {
        _isLoggedIn = nextLoggedIn;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Ошибка проверки логина: $e');
    }
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _hidePricePoints = prefs.getBool('hide_price_points') ?? false;
      _sendRetailPrice = prefs.getBool('send_retail_price') ?? false;
      notifyListeners();
    } catch (e) {
      debugPrint('Ошибка загрузки настроек: $e');
    }
  }

  Future<void> updateSettings({
    bool? hidePricePoints,
    bool? sendRetailPrice,
  }) async {
    bool nextHide = hidePricePoints ?? _hidePricePoints;
    bool nextRetail = sendRetailPrice ?? _sendRetailPrice;

    // Mutual exclusion matches the UI toggle semantics.
    if (hidePricePoints == true) {
      nextRetail = false;
    } else if (sendRetailPrice == true) {
      nextHide = false;
    }

    _hidePricePoints = nextHide;
    _sendRetailPrice = nextRetail;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('hide_price_points', _hidePricePoints);
      await prefs.setBool('send_retail_price', _sendRetailPrice);
    } catch (e) {
      debugPrint('Ошибка сохранения настроек: $e');
    }
  }

  Future<void> _loadCart() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cartStr = prefs.getString('cart_data');
      if (cartStr != null) {
        _cart = Map<String, int>.from(jsonDecode(cartStr));
      }
      final giftStr = prefs.getString('gift_items');
      if (giftStr != null) {
        _giftItems = Map<String, int>.from(jsonDecode(giftStr));
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Ошибка загрузки корзины: $e');
    }
  }

  Future<void> _saveCart() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('cart_data', jsonEncode(_cart));
      await prefs.setString('gift_items', jsonEncode(_giftItems));
    } catch (e) {
      debugPrint('Ошибка сохранения корзины: $e');
    }
  }

  int getCartQuantity(int productId) => _cart[productId.toString()] ?? 0;

  Future<void> addToCart(int productId) async {
    final key = productId.toString();
    _cart[key] = (_cart[key] ?? 0) + 1;
    notifyListeners();
    await _saveCart();
  }

  Future<void> removeFromCart(int productId) async {
    final key = productId.toString();
    if ((_cart[key] ?? 0) > 1) {
      _cart[key] = _cart[key]! - 1;
    } else {
      _cart.remove(key);
    }
    notifyListeners();
    await _saveCart();
  }

  Future<void> setCartAndGifts(
    Map<String, int> newCart,
    Map<String, int> newGiftItems,
  ) async {
    _cart = Map<String, int>.from(newCart);
    _giftItems = Map<String, int>.from(newGiftItems);
    notifyListeners();
    await _saveCart();
  }

  Future<void> clearCart() async {
    _cart = {};
    _giftItems = {};
    notifyListeners();
    await _saveCart();
  }

  Future<void> loadData({bool refresh = false, bool syncRemote = true}) async {
    final results = await Future.wait([
      dataManager.getLocalData(),
      dataManager.getLocalUserData(),
    ]);

    final localData = results[0] as AppData;
    final localUserData = results[1] as UserData;

    _appData = localData;
    _userData = localUserData;
    _shuffledProducts = List.from(localData.products)..shuffle();
    if (!refresh) {
      _isLoading = localData.products.isEmpty && localData.articles.isEmpty;
    }
    notifyListeners();

    if (!syncRemote) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    if (refresh) {
      syncRemoteData();
      return;
    }

    await syncRemoteData();
  }

  Future<void> syncRemoteData() async {
    final isUpdated = await dataManager.syncWithGitHub();

    if (!kIsWeb &&
        dataManager.remoteAppVersion > currentAppVersion &&
        !_updateDialogShown &&
        dataManager.appUpdateUrl.isNotEmpty) {
      _updateDialogShown = true;
      _pendingUpdateUrl = dataManager.appUpdateUrl;
    }

    if (isUpdated) {
      final newData = await dataManager.getLocalData();
      final newUserData = await dataManager.getLocalUserData();
      _appData = newData;
      _userData = newUserData;
      _shuffledProducts = List.from(newData.products)..shuffle();
    }

    _isLoading = false;
    notifyListeners();
  }

  void consumePendingUpdateUrl() {
    _pendingUpdateUrl = null;
  }

  Future<bool> deleteContent(
    Article item,
    bool isArticle,
    String githubToken,
  ) async {
    if (isArticle) {
      _userData.articles.removeWhere((e) => e.id == item.id);
    } else {
      _userData.reviews.removeWhere((e) => e.id == item.id);
    }
    notifyListeners();

    await dataManager.saveLocalUserData(_userData);
    return dataManager.uploadUserDataToGitHub(_userData, githubToken);
  }
}

/// Exposes [AppController] to descendant widgets and rebuilds dependents on changes.
class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in widget tree');
    return scope!.notifier!;
  }

  static AppController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppScope>()?.notifier;
  }
}
