import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import '../models/receipt.dart';

class ReceiptRepository {
  static const _dbName = 'receiptforge.db';
  static const _version = 1;
  static const _table = 'receipts';

  Database? _db;

  Future<Database> get _database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), _dbName);
    return openDatabase(
      path,
      version: _version,
      onCreate: (db, _) => db.execute('''
        CREATE TABLE $_table (
          id TEXT PRIMARY KEY,
          merchant TEXT NOT NULL,
          amount REAL NOT NULL,
          currency TEXT NOT NULL,
          date TEXT NOT NULL,
          category TEXT NOT NULL,
          notes TEXT,
          image_path TEXT,
          created_at TEXT NOT NULL
        )
      '''),
    );
  }

  Future<void> insert(Receipt r) async {
    final db = await _database;
    await db.insert(_table, r.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> update(Receipt r) async {
    final db = await _database;
    await db.update(_table, r.toMap(), where: 'id = ?', whereArgs: [r.id]);
  }

  Future<void> delete(String id) async {
    final db = await _database;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Receipt>> getAll() async {
    final db = await _database;
    final rows = await db.query(_table, orderBy: 'date DESC');
    return rows.map(Receipt.fromMap).toList();
  }

  Future<List<Receipt>> getByCategory(String category) async {
    final db = await _database;
    final rows = await db.query(_table, where: 'category = ?', whereArgs: [category], orderBy: 'date DESC');
    return rows.map(Receipt.fromMap).toList();
  }

  Future<double> getTotalSpent() async {
    final db = await _database;
    final result = await db.rawQuery('SELECT SUM(amount) as total FROM $_table');
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }
}
