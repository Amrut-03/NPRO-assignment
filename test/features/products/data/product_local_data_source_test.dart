import 'package:flutter_test/flutter_test.dart';
import 'package:npro_smart_retail/core/database/app_database.dart';
import 'package:npro_smart_retail/features/products/data/datasources/product_local_data_source.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../fixtures/product_fixtures.dart';

void main() {
  late AppDatabase database;
  late ProductLocalDataSourceImpl dataSource;

  setUpAll(sqfliteFfiInit);

  setUp(() {
    database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    dataSource = ProductLocalDataSourceImpl(database);
  });

  tearDown(() => database.close());

  test(
    'upserting the same products twice does not create duplicates',
    () async {
      await dataSource.upsertProducts(productModels(1, 5));
      await dataSource.upsertProducts(productModels(1, 5));

      expect(await dataSource.count(), 5);
    },
  );

  test('upsert updates changed fields of an existing product', () async {
    await dataSource.upsertProducts([productModel(1, title: 'Old name')]);
    await dataSource.upsertProducts([productModel(1, title: 'New name')]);

    final stored = await dataSource.getProductById(1);
    expect(stored?.title, 'New name');
    expect(await dataSource.count(), 1);
  });

  test('pages are ordered by id with limit and offset', () async {
    await dataSource.upsertProducts(productModels(1, 25).reversed.toList());

    final first = await dataSource.getProducts(limit: 10, offset: 0);
    final last = await dataSource.getProducts(limit: 10, offset: 20);

    expect(first.map((p) => p.id), List.generate(10, (i) => i + 1));
    expect(last.map((p) => p.id), [21, 22, 23, 24, 25]);
  });

  test('search matches title, category and brand case-insensitively', () async {
    await dataSource.upsertProducts([
      productModel(1, title: 'iPhone 15', category: 'smartphones'),
      productModel(2, title: 'Red Lipstick', category: 'beauty'),
      productModel(3, title: 'Table', category: 'furniture'),
    ]);

    final byTitle = await dataSource.searchProducts(
      query: 'IPHONE',
      limit: 10,
      offset: 0,
    );
    final byCategory = await dataSource.searchProducts(
      query: 'beauty',
      limit: 10,
      offset: 0,
    );
    final byBrand = await dataSource.searchProducts(
      query: 'brand 3',
      limit: 10,
      offset: 0,
    );

    expect(byTitle.single.id, 1);
    expect(byCategory.single.id, 2);
    expect(byBrand.single.id, 3);
  });

  test('replaceAll mirrors the server and removes deleted products', () async {
    await dataSource.upsertProducts(productModels(1, 5));

    await dataSource.replaceAll(productModels(3, 4)); // ids 3..6

    final all = await dataSource.getProducts(limit: 50, offset: 0);
    expect(all.map((p) => p.id), [3, 4, 5, 6]);
  });

  test('stores and reads the last sync time', () async {
    expect(await dataSource.getLastSyncedAt(), isNull);

    final time = DateTime(2026, 11, 27, 10, 30);
    await dataSource.setLastSyncedAt(time);

    expect(await dataSource.getLastSyncedAt(), time);
  });
}
