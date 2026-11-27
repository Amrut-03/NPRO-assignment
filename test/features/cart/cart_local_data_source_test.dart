import 'package:flutter_test/flutter_test.dart';
import 'package:npro_smart_retail/core/database/app_database.dart';
import 'package:npro_smart_retail/features/cart/data/datasources/cart_local_data_source.dart';
import 'package:npro_smart_retail/features/cart/data/models/cart_item_model.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../fixtures/product_fixtures.dart';

void main() {
  late AppDatabase database;
  late CartLocalDataSourceImpl cart;

  setUpAll(sqfliteFfiInit);

  setUp(() {
    database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    cart = CartLocalDataSourceImpl(database);
  });

  tearDown(() => database.close());

  CartItemModel item(int id, {int quantity = 1}) =>
      CartItemModel.fromProduct(product(id), quantity: quantity);

  test('adding the same product twice increases its quantity', () async {
    await cart.addOrIncrement(item(1));
    await cart.addOrIncrement(item(1));

    final items = await cart.getItems();
    expect(items, hasLength(1));
    expect(items.single.quantity, 2);
  });

  test('quantity never exceeds stock', () async {
    await cart.addOrIncrement(item(1, quantity: 19)); // stock is 20
    await cart.addOrIncrement(item(1, quantity: 5));

    expect((await cart.getItems()).single.quantity, 20);
  });

  test('setting quantity to 0 removes the item', () async {
    await cart.addOrIncrement(item(1));
    await cart.addOrIncrement(item(2));

    await cart.setQuantity(1, 0);

    final items = await cart.getItems();
    expect(items.map((i) => i.productId), [2]);
  });

  test('remove and clear', () async {
    await cart.addOrIncrement(item(1));
    await cart.addOrIncrement(item(2));

    await cart.remove(2);
    expect(await cart.getItems(), hasLength(1));

    await cart.clear();
    expect(await cart.getItems(), isEmpty);
  });
}
