import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/error/exceptions.dart';
import '../models/product_model.dart';

abstract interface class ProductLocalDataSource {
  /// Inserts or updates products by id. Never creates duplicates.
  Future<void> upsertProducts(List<ProductModel> products);

  Future<List<ProductModel>> getProducts({
    required int limit,
    required int offset,
  });

  Future<List<ProductModel>> searchProducts({
    required String query,
    required int limit,
    required int offset,
  });

  Future<ProductModel?> getProductById(int id);

  /// Makes the cache an exact mirror of [products]: upserts all of them and
  /// deletes rows the server no longer returns.
  Future<void> replaceAll(List<ProductModel> products);

  Future<int> count();

  Future<DateTime?> getLastSyncedAt();

  Future<void> setLastSyncedAt(DateTime time);
}

class ProductLocalDataSourceImpl implements ProductLocalDataSource {
  ProductLocalDataSourceImpl(this._appDatabase);

  final AppDatabase _appDatabase;

  static const _table = AppDatabase.productsTable;
  static const _lastSyncKey = 'products_last_synced_at';

  @override
  Future<void> upsertProducts(List<ProductModel> products) => _guard(() async {
    if (products.isEmpty) return;
    final db = await _appDatabase.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final batch = db.batch();
    for (final p in products) {
      batch.insert(
        _table,
        p.toDb(syncedAt: now),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  });

  @override
  Future<List<ProductModel>> getProducts({
    required int limit,
    required int offset,
  }) => _guard(() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      _table,
      orderBy: 'id ASC',
      limit: limit,
      offset: offset,
    );
    return rows.map(ProductModel.fromDb).toList();
  });

  @override
  Future<List<ProductModel>> searchProducts({
    required String query,
    required int limit,
    required int offset,
  }) => _guard(() async {
    final db = await _appDatabase.database;
    final pattern = '%${query.trim().toLowerCase()}%';
    final rows = await db.query(
      _table,
      where:
          'LOWER(title) LIKE ? OR LOWER(category) LIKE ? '
          'OR LOWER(IFNULL(brand, \'\')) LIKE ?',
      whereArgs: [pattern, pattern, pattern],
      orderBy: 'id ASC',
      limit: limit,
      offset: offset,
    );
    return rows.map(ProductModel.fromDb).toList();
  });

  @override
  Future<ProductModel?> getProductById(int id) => _guard(() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      _table,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : ProductModel.fromDb(rows.first);
  });

  @override
  Future<void> replaceAll(List<ProductModel> products) => _guard(() async {
    final db = await _appDatabase.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final p in products) {
        batch.insert(
          _table,
          p.toDb(syncedAt: now),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      // Ids are integers from our own model, so building the list is safe.
      final ids = products.map((p) => p.id).join(',');
      batch.delete(_table, where: ids.isEmpty ? null : 'id NOT IN ($ids)');
      await batch.commit(noResult: true);
    });
  });

  @override
  Future<int> count() => _guard(() async {
    final db = await _appDatabase.database;
    final result = await db.rawQuery('SELECT COUNT(*) AS c FROM $_table');
    return Sqflite.firstIntValue(result) ?? 0;
  });

  @override
  Future<DateTime?> getLastSyncedAt() => _guard(() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      AppDatabase.syncMetaTable,
      where: 'key = ?',
      whereArgs: [_lastSyncKey],
    );
    if (rows.isEmpty) return null;
    final millis = int.tryParse(rows.first['value']! as String);
    return millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
  });

  @override
  Future<void> setLastSyncedAt(DateTime time) => _guard(() async {
    final db = await _appDatabase.database;
    await db.insert(AppDatabase.syncMetaTable, {
      'key': _lastSyncKey,
      'value': '${time.millisecondsSinceEpoch}',
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  });

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DatabaseException catch (e) {
      throw CacheException('Database error: ${e.toString()}');
    }
  }
}
