import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/product.dart';
import '../models/bill.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('scansy.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(
      path,
      version: 3,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE products(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_code TEXT,
        name TEXT NOT NULL UNIQUE COLLATE NOCASE,
        category TEXT,
        mrp REAL NOT NULL,
        quantity INTEGER NOT NULL,
        supplier TEXT,
        created_at TEXT NOT NULL
      )
    ''');
    await _createBillTables(db);
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) await _createBillTables(db);
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE products ADD COLUMN item_code TEXT');
      await db.execute('ALTER TABLE products ADD COLUMN category TEXT');
      await db.execute('ALTER TABLE products ADD COLUMN supplier TEXT');
    }
  }

  Future<void> _createBillTables(Database db) async {
    await db.execute('''
      CREATE TABLE bills(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        total_amount REAL NOT NULL,
        item_count INTEGER NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE bill_items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        bill_id INTEGER NOT NULL,
        product_name TEXT NOT NULL,
        mrp REAL NOT NULL,
        quantity INTEGER NOT NULL,
        subtotal REAL NOT NULL,
        FOREIGN KEY (bill_id) REFERENCES bills(id) ON DELETE CASCADE
      )
    ''');
  }

  // ── Product CRUD ──
  Future<int> insertProduct(Product product) async {
    final db = await database;
    return await db.insert(
      'products',
      product.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<List<Product>> getAllProducts() async {
    final db = await database;
    final maps = await db.query('products', orderBy: 'created_at ASC');
    return maps.map((map) => Product.fromMap(map)).toList();
  }

  Future<bool> isNameUnique(String name, {int? excludeId}) async {
    final db = await database;
    final result = await db.query(
      'products',
      where: excludeId != null
          ? 'LOWER(name) = LOWER(?) AND id != ?'
          : 'LOWER(name) = LOWER(?)',
      whereArgs: excludeId != null ? [name, excludeId] : [name],
    );
    return result.isEmpty;
  }

  Future<int> updateProduct(Product product) async {
    final db = await database;
    return await db.update(
      'products',
      product.toMap(),
      where: 'id = ?',
      whereArgs: [product.id],
    );
  }

  Future<int> deleteProduct(int id) async {
    final db = await database;
    return await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<String>> getCategories() async {
    final db = await database;
    final r = await db.rawQuery(
      'SELECT DISTINCT category FROM products WHERE category IS NOT NULL ORDER BY category',
    );
    return r.map((m) => m['category'] as String).toList();
  }

  // ── Bulk Import ──
  Future<int> replaceAllProducts(List<Product> products) async {
    final db = await database;
    final cleanProducts = _uniqueProductsByName(products);

    return db.transaction((txn) async {
      await txn.delete('products');
      int count = 0;
      for (final p in cleanProducts) {
        await txn.insert(
          'products',
          p.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        count++;
      }
      return count;
    });
  }

  Future<Map<String, int>> mergeProducts(List<Product> products) async {
    final db = await database;
    final cleanProducts = _uniqueProductsByName(products);

    return db.transaction((txn) async {
      int added = 0, updated = 0;
      for (final p in cleanProducts) {
        // Try to match by item_code first, then by name
        List<Map<String, dynamic>> existing = [];
        if (p.itemCode != null && p.itemCode!.isNotEmpty) {
          existing = await txn.query(
            'products',
            where: 'item_code = ?',
            whereArgs: [p.itemCode],
          );
        }
        if (existing.isEmpty) {
          existing = await txn.query(
            'products',
            where: 'LOWER(name) = LOWER(?)',
            whereArgs: [p.name],
          );
        }

        if (existing.isNotEmpty) {
          final existingId = existing.first['id'] as int;
          await txn.update(
            'products',
            p.copyWith(id: existingId).toMap(),
            where: 'id = ?',
            whereArgs: [existingId],
          );
          updated++;
        } else {
          await txn.insert(
            'products',
            p.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
          added++;
        }
      }
      return {'added': added, 'updated': updated};
    });
  }

  List<Product> _uniqueProductsByName(List<Product> products) {
    final byName = <String, Product>{};
    for (final product in products) {
      byName[product.name.trim().toLowerCase()] = product;
    }
    return byName.values.toList();
  }

  // ── Bill CRUD ──
  Future<int> insertBill(Bill bill, List<BillItem> items) async {
    final db = await database;
    final billId = await db.insert('bills', bill.toMap());
    for (final item in items) {
      await db.insert('bill_items', item.toMap(billId));
    }
    return billId;
  }

  Future<List<Bill>> getAllBills() async {
    final db = await database;
    final billMaps = await db.query('bills', orderBy: 'created_at DESC');
    final bills = <Bill>[];
    for (final map in billMaps) {
      final itemMaps = await db.query(
        'bill_items',
        where: 'bill_id = ?',
        whereArgs: [map['id']],
      );
      final items = itemMaps.map((m) => BillItem.fromMap(m)).toList();
      bills.add(Bill.fromMap(map, items));
    }
    return bills;
  }

  Future<int> deleteBill(int id) async {
    final db = await database;
    await db.delete('bill_items', where: 'bill_id = ?', whereArgs: [id]);
    return await db.delete('bills', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> getBillCount() async {
    final db = await database;
    final r = await db.rawQuery('SELECT COUNT(*) as c FROM bills');
    return Sqflite.firstIntValue(r) ?? 0;
  }

  Future<double> getTodaySales() async {
    final db = await database;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final r = await db.rawQuery(
      "SELECT COALESCE(SUM(total_amount),0) as s FROM bills WHERE created_at LIKE '$today%'",
    );
    return (r.first['s'] as num).toDouble();
  }
}
