import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shop_app/main.dart';
import 'package:shop_app/models.dart';
import 'package:shop_app/state/app_controller.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  AppController createSeededController() {
    final controller = AppController();
    controller.seedForTest(
      appData: AppData(
        products: [
          Product(
            id: 1,
            name: 'Бальзам Алтай',
            description: 'Натуральный травяной бальзам',
            image: '',
            price: 1200,
            retailPrice: 1500,
            points: 600,
            category: 'Бальзамы',
          ),
        ],
        articles: [],
        categories: ['Бальзамы'],
        reviews: [
          Article(
            id: 101,
            title: 'Отличный эффект',
            content: 'Очень понравился результат применения',
            image: '',
          ),
        ],
      ),
      userData: UserData(articles: [], reviews: []),
    );
    return controller;
  }

  testWidgets('HomeScreen renders catalog, cart badge, and tabs',
      (WidgetTester tester) async {
    final controller = createSeededController();
    await tester.pumpWidget(MyApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('INFINITY'), findsOneWidget);
    expect(find.text('Бальзам Алтай'), findsOneWidget);
    expect(find.text('1200 ₽'), findsOneWidget);

    // Add item to cart and verify badge appears
    await tester.tap(find.text('В корзину'));
    await tester.pumpAndSettle();
    expect(controller.totalCartItems, 1);

    // Switch to Reviews tab and verify search filters items
    await tester.tap(find.text('Отзывы'));
    await tester.pumpAndSettle();
    expect(find.text('Отличный эффект'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'несуществующий');
    await tester.pumpAndSettle();
    expect(find.text('Отзывы не найдены'), findsOneWidget);
  });

  testWidgets('Settings sheet and theme toggle update AppController',
      (WidgetTester tester) async {
    final controller = createSeededController();
    await tester.pumpWidget(MyApp(controller: controller));
    await tester.pumpAndSettle();

    // Toggle theme via AppBar icon
    expect(controller.themeMode, ThemeMode.light);
    await tester.tap(find.byIcon(Icons.dark_mode_outlined));
    await tester.pumpAndSettle();
    expect(controller.themeMode, ThemeMode.dark);

    // Open settings bottom sheet and enable retail price
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Настройки'), findsOneWidget);

    await tester.tap(find.text('Отправлять с розничной ценой'));
    await tester.pumpAndSettle();
    expect(controller.sendRetailPrice, isTrue);
    expect(controller.hidePricePoints, isFalse);
  });
}
