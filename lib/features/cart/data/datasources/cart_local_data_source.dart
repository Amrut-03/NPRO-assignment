import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/error/exceptions.dart';
import '../models/cart_item_model.dart';

abstract interface class CartLocalDataSource {
  Future<List<CartItemModel>> getItems();

  /// Inserts the item, or adds [CartItemModel.quantity] to the existing row.
  Future<void> addOrIncrement(CartItemModel item);

  Future<void> setQuantity(int productId, int quantity);

  Future<void> remove(int productId);

  Future<void> clear();
}

class CartLocalDataSourceImpl implements CartLocalDataSource {
  CartLocalDataSourceImpl(this._appDatabase);

  final AppDatabase _appDatabase;

  static const _table = AppDatabase.cartTable;

  @override
  Future<List<CartItemModel>> getItems() => _guard(() async {
    final db = await _appDatabase.database;
    final rows = await db.query(_table, orderBy: 'added_at ASC');
    return rows.map(CartItemModel.fromDb).toList();
  });

  @override
  Future<void> addOrIncrement(CartItemModel item) => _guard(() async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      final existing = await txn.query(
        _table,
        columns: ['quantity'],
        where: 'product_id = ?',
        whereArgs: [item.productId],
      );
      if (existing.isEmpty) {
        await txn.insert(_table, item.toDb());
        return;
      }
      final current = existing.first['quantity']! as int;
      var next = current + item.quantity;
      if (item.stock > 0 && next > item.stock) next = item.stock;
      await txn.update(
        _table,
        {
          'quantity': next,
          // Refresh product info in case the price or stock changed.
          'title': item.title,
          'price': item.price,
          'thumbnail': item.thumbnail,
          'stock': item.stock,
        },
        where: 'product_id = ?',
        whereArgs: [item.productId],
      );
    });
  });

  @override
  Future<void> setQuantity(int productId, int quantity) => _guard(() async {
    final db = await _appDatabase.database;
    if (quantity <= 0) {
      await db.delete(_table, where: 'product_id = ?', whereArgs: [productId]);
      return;
    }
    await db.update(
      _table,
      {'quantity': quantity},
      where: 'product_id = ?',
      whereArgs: [productId],
    );
  });

  @override
  Future<void> remove(int productId) => _guard(() async {
    final db = await _appDatabase.database;
    await db.delete(_table, where: 'product_id = ?', whereArgs: [productId]);
  });

  @override
  Future<void> clear() => _guard(() async {
    final db = await _appDatabase.database;
    await db.delete(_table);
  });

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DatabaseException catch (e) {
      throw CacheException('Cart storage error: ${e.toString()}');
    }
  }
}
