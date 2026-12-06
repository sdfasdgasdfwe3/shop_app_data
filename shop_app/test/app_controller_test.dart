import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shop_app/data_manager.dart';
import 'package:shop_app/models.dart';
import 'package:shop_app/state/app_controller.dart';

class _FakeDataManager extends DataManager {
  AppData localAppData;
  UserData localUserData;
  bool syncResult;
  bool uploadResult;
  int remoteVersion;
  String updateUrl;
  int uploadCallCount = 0;

  _FakeDataManager({
    AppData? localAppData,
    UserData? localUserData,
    this.syncResult = false,
    this.uploadResult = true,
    this.remoteVersion = 1,
    this.updateUrl = '',
  })  : localAppData = localAppData ??
            AppData(products: [], articles: [], categories: [], reviews: []),
        localUserData = localUserData ?? UserData(articles: [], reviews: []);

  @override
  Future<AppData> getLocalData() async => localAppData;

  @override
  Future<UserData> getLocalUserData() async => localUserData;

  @override
  Future<void> saveLocalUserData(UserData data) async {
    localUserData = data;
  }

  @override
  Future<bool> syncWithGitHub() async {
    remoteAppVersion = remoteVersion;
    appUpdateUrl = updateUrl;
    return syncResult;
  }

  @override
  Future<bool> uploadUserDataToGitHub(UserData data, String token) async {
    uploadCallCount++;
    return uploadResult;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('init loads persisted theme, settings, login, cart, and local data',
      () async {
    SharedPreferences.setMockInitialValues({
      'theme_mode': 'dark',
      'hide_price_points': true,
      'send_retail_price': false,
      'saved_auth_user': '{"partnerId":"123"}',
      'cart_data': jsonEncode({'1': 2}),
      'gift_items': jsonEncode({'2': 1}),
    });

    final fakeDm = _FakeDataManager(
      localAppData: AppData(
        products: [
          Product(
            id: 1,
            name: 'Товар 1',
            description: 'Описание',
            image: '',
            price: 500,
            points: 250,
            category: 'Категория',
          ),
        ],
        articles: [],
        categories: ['Категория'],
        reviews: [],
      ),
    );

    final controller = AppController(dataManager: fakeDm);
    await controller.init(syncRemote: false);

    expect(controller.themeMode, ThemeMode.dark);
    expect(controller.hidePricePoints, isTrue);
    expect(controller.sendRetailPrice, isFalse);
    expect(controller.isLoggedIn, isTrue);
    expect(controller.cart, {'1': 2});
    expect(controller.giftItems, {'2': 1});
    expect(controller.totalCartItems, 3);
    expect(controller.appData.products.length, 1);
    expect(controller.isLoading, isFalse);
  });

  test('cart mutations update totals and persist to SharedPreferences',
      () async {
    final controller = AppController(dataManager: _FakeDataManager());
    await controller.init(syncRemote: false);

    await controller.addToCart(42);
    await controller.addToCart(42);
    expect(controller.getCartQuantity(42), 2);
    expect(controller.totalCartItems, 2);

    await controller.removeFromCart(42);
    expect(controller.getCartQuantity(42), 1);

    await controller.removeFromCart(42);
    expect(controller.getCartQuantity(42), 0);
    expect(controller.cart, isEmpty);

    await controller.setCartAndGifts({'7': 3}, {'8': 2});
    expect(controller.totalCartItems, 5);

    final prefs = await SharedPreferences.getInstance();
    expect(jsonDecode(prefs.getString('cart_data')!), {'7': 3});
    expect(jsonDecode(prefs.getString('gift_items')!), {'8': 2});

    await controller.clearCart();
    expect(controller.totalCartItems, 0);
  });

  test('updateSettings keeps hidePricePoints and sendRetailPrice mutually exclusive',
      () async {
    final controller = AppController(dataManager: _FakeDataManager());
    await controller.init(syncRemote: false);

    await controller.updateSettings(hidePricePoints: true);
    expect(controller.hidePricePoints, isTrue);
    expect(controller.sendRetailPrice, isFalse);

    await controller.updateSettings(sendRetailPrice: true);
    expect(controller.hidePricePoints, isFalse);
    expect(controller.sendRetailPrice, isTrue);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('hide_price_points'), isFalse);
    expect(prefs.getBool('send_retail_price'), isTrue);
  });

  test('toggleTheme switches and persists themeMode', () async {
    final controller = AppController(dataManager: _FakeDataManager());
    await controller.init(syncRemote: false);

    expect(controller.themeMode, ThemeMode.light);
    await controller.toggleTheme();
    expect(controller.themeMode, ThemeMode.dark);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('theme_mode'), 'dark');
  });

  test('deleteContent removes item from userData and calls upload', () async {
    final review = Article(id: 99, title: 'Отзыв', content: 'Текст', image: '');
    final fakeDm = _FakeDataManager(
      localUserData: UserData(articles: [], reviews: [review]),
      uploadResult: true,
    );
    final controller = AppController(dataManager: fakeDm);
    await controller.init(syncRemote: false);

    final ok = await controller.deleteContent(review, false, 'dummy-token');
    expect(ok, isTrue);
    expect(controller.userData.reviews, isEmpty);
    expect(fakeDm.uploadCallCount, 1);

    final failingDm = _FakeDataManager(uploadResult: false);
    final failingController = AppController(dataManager: failingDm);
    await failingController.init(syncRemote: false);
    expect(
      await failingController.deleteContent(review, false, 'dummy-token'),
      isFalse,
    );
  });

  test('syncRemoteData refreshes catalog and flags pending update', () async {
    final fakeDm = _FakeDataManager(
      syncResult: true,
      remoteVersion: AppController.currentAppVersion + 1,
      updateUrl: 'https://example.com/app.apk',
    );
    final controller = AppController(dataManager: fakeDm);
    await controller.init(syncRemote: false);

    fakeDm.localAppData = AppData(
      products: [
        Product(
          id: 5,
          name: 'Новый товар',
          description: 'Описание',
          image: '',
          price: 900,
          points: 450,
          category: 'Сиропы',
        ),
      ],
      articles: [],
      categories: ['Сиропы'],
      reviews: [],
    );

    await controller.syncRemoteData();

    expect(controller.appData.products.length, 1);
    expect(controller.pendingUpdateUrl, 'https://example.com/app.apk');
    controller.consumePendingUpdateUrl();
    expect(controller.pendingUpdateUrl, isNull);
  });
}
