import 'package:flutter_test/flutter_test.dart';
import 'package:shop_app/models.dart';

void main() {
  group('Product', () {
    test('fromJson parses all fields and falls back gracefully', () {
      final full = Product.fromJson({
        'id': 10,
        'name': 'Сироп',
        'description': 'Описание',
        'image': 'syrup.jpg',
        'price': 1000,
        'retail_price': 1300,
        'points': 500,
        'category': 'Сиропы',
      });

      expect(full.id, 10);
      expect(full.name, 'Сироп');
      expect(full.price, 1000);
      expect(full.retailPrice, 1300);
      expect(full.points, 500);
      expect(full.category, 'Сиропы');

      final fallback = Product.fromJson({
        'id': 11,
        'name': 'Крем',
        'description': 'Без розницы',
        'image': 'cream.jpg',
        'price': 800,
      });

      expect(fallback.points, 800);
      expect(fallback.retailPrice, 800);
      expect(fallback.category, '');
    });

    test('fromJson supports camelCase retailPrice and round-trips via toJson', () {
      final product = Product.fromJson({
        'id': 12,
        'name': 'Бальзам',
        'description': 'Текст',
        'image': 'balm.jpg',
        'price': 600,
        'retailPrice': 900,
        'points': 300,
        'category': 'Бальзамы',
      });

      expect(product.retailPrice, 900);
      expect(product.toJson(), {
        'id': 12,
        'name': 'Бальзам',
        'description': 'Текст',
        'image': 'balm.jpg',
        'price': 600,
        'points': 300,
        'category': 'Бальзамы',
        'retail_price': 900,
      });
    });
  });

  group('AppData & UserData', () {
    test('AppData.fromJson handles empty map safely', () {
      final empty = AppData.fromJson({});
      expect(empty.products, isEmpty);
      expect(empty.articles, isEmpty);
      expect(empty.categories, isEmpty);
      expect(empty.reviews, isEmpty);
    });

    test('UserData round-trips articles and reviews', () {
      final userData = UserData.fromJson({
        'articles': [
          {'id': 1, 'title': 'Статья', 'content': 'Текст'},
        ],
        'reviews': [
          {'id': 2, 'title': 'Отзыв', 'content': 'Отлично', 'image': 'r.jpg'},
        ],
      });

      expect(userData.articles.length, 1);
      expect(userData.articles.first.image, '');
      expect(userData.reviews.length, 1);
      expect(userData.reviews.first.image, 'r.jpg');

      final encoded = userData.toJson();
      expect((encoded['reviews'] as List).first['title'], 'Отзыв');
    });
  });
}
