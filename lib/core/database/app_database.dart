import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Owns the SQLite connection and schema.
///
/// Tables:
/// * `products`   – local cache of the dummyjson catalogue. `id` is the
///   server id and the PRIMARY KEY, so writing the same product twice
///   replaces the row instead of creating a duplicate.
/// * `cart_items` – the shopping cart, kept on the device so it survives
///   restarts and works offline.
/// * `sync_meta`  – small key/value table, e.g. last successful sync time.
class AppDatabase {
  AppDatabase({DatabaseFactory? factory, this.path})
    : _factory = factory ?? databaseFactory;

  static const _dbName = 'npro_smart_retail.db';
  static const _version = 1;

  static const productsTable = 'products';
  static const cartTable = 'cart_items';
  static const syncMetaTable = 'sync_meta';

  final DatabaseFactory _factory;
  final String? path;
  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final dbPath = path ?? p.join(await _factory.getDatabasesPath(), _dbName);
    return _factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: _version,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _onCreate,
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    final batch = db.batch()
      ..execute('''
        CREATE TABLE $productsTable (
          id INTEGER PRIMARY KEY,
          title TEXT NOT NULL,
          description TEXT NOT NULL DEFAULT '',
          category TEXT NOT NULL DEFAULT '',
          price REAL NOT NULL,
          discount_percentage REAL NOT NULL DEFAULT 0,
          rating REAL NOT NULL DEFAULT 0,
          stock INTEGER NOT NULL DEFAULT 0,
          brand TEXT,
          thumbnail TEXT NOT NULL DEFAULT '',
          images TEXT NOT NULL DEFAULT '[]',
          availability_status TEXT,
          warranty_information TEXT,
          shipping_information TEXT,
          return_policy TEXT,
          synced_at INTEGER NOT NULL
        )
      ''')
      ..execute('CREATE INDEX idx_products_title ON $productsTable(title)')
      ..execute(
        'CREATE INDEX idx_products_category ON $productsTable(category)',
      )
      ..execute('''
        CREATE TABLE $cartTable (
          product_id INTEGER PRIMARY KEY,
          title TEXT NOT NULL,
          price REAL NOT NULL,
          thumbnail TEXT NOT NULL DEFAULT '',
          stock INTEGER NOT NULL DEFAULT 0,
          quantity INTEGER NOT NULL CHECK (quantity > 0),
          added_at INTEGER NOT NULL
        )
      ''')
      ..execute('''
        CREATE TABLE $syncMetaTable (
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL
        )
      ''');
    await batch.commit(noResult: true);
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
