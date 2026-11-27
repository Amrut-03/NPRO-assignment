import 'package:flutter_test/flutter_test.dart';
import 'package:npro_smart_retail/features/products/data/models/product_model.dart';

import '../../../fixtures/product_fixtures.dart';

void main() {
  test('parses dummyjson product, ignoring unknown fields', () {
    final model = ProductModel.fromJson(sampleProductJson);

    expect(model.id, 1);
    expect(model.title, 'Essence Mascara Lash Princess');
    expect(model.price, 9.99);
    expect(model.brand, 'Essence');
    expect(model.images, hasLength(1));
    expect(model.availabilityStatus, 'Low Stock');
  });

  test('handles missing optional fields (e.g. no brand)', () {
    final json = Map<String, dynamic>.from(sampleProductJson)
      ..remove('brand')
      ..remove('images')
      ..['price'] = 12; // int price from API

    final model = ProductModel.fromJson(json);

    expect(model.brand, isNull);
    expect(model.images, isEmpty);
    expect(model.price, 12.0);
  });

  test('database round trip keeps every field', () {
    final original = productModel(7);
    final restored = ProductModel.fromDb(original.toDb(syncedAt: 0));

    expect(restored.toEntity(), original.toEntity());
  });

  test('response knows whether more pages exist', () {
    final response = ProductsResponseModel.fromJson({
      'products': [sampleProductJson],
      'total': 194,
      'skip': 0,
      'limit': 1,
    });

    expect(response.hasMore, isTrue);
  });
}
