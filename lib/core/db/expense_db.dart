import 'dart:async';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../../models/expense.dart';

class ExpenseDB {
  ExpenseDB._();
  static final ExpenseDB instance = ExpenseDB._();

  static const _dbName = 'daily_spliter.db';
  static const _dbVersion = 2; // ⬅️ bump version
  static const _table = 'expenses';

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, _dbName);
    _db = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE $_table(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            payer TEXT NOT NULL,
            amount REAL NOT NULL,
            date TEXT NOT NULL,
            participants TEXT NOT NULL,
            paid_amounts TEXT,     -- JSON (Map<String,double>)
            settled_at TEXT
          )
        ''');
      },
      onUpgrade: (db, oldV, newV) async {
        if (oldV < 2) {
          // เพิ่มคอลัมน์ใหม่ถ้ายังไม่มี
          await db.execute(
              'ALTER TABLE $_table ADD COLUMN paid_amounts TEXT');
          // ถ้าตารางเก่าเคยมี paid_people ให้ migrate เป็น paid_amounts (หัวละเต็ม)
          // *optional:* ข้ามได้หากไม่มีคอลัมน์เก่า
          // (ไม่ใส่โค้ดอ่านคอลัมน์เก่าเพราะบางฐานอาจไม่มี)
        }
      },
    );
    return _db!;
  }

  Future<int> insertExpense(Expense e) async {
    final db = await database;
    return db.insert(_table, e.toMap());
  }

  Future<int> updateExpense(Expense e) async {
    final db = await database;
    return db.update(_table, e.toMap(), where: 'id=?', whereArgs: [e.id]);
  }

  Future<int> deleteExpense(int id) async {
    final db = await database;
    return db.delete(_table, where: 'id=?', whereArgs: [id]);
  }

  Future<List<Expense>> getAllExpenses() async {
    final db = await database;
    final rows = await db.query(_table, orderBy: 'date DESC, id DESC');
    return rows.map((m) => Expense.fromMap(m)).toList();
  }

  /// ลบรายการที่ settled เกิน 24 ชม.
  Future<int> purgeOldSettled() async {
    final db = await database;
    final now = DateTime.now();
    final all = await db.query(_table, where: 'settled_at IS NOT NULL');
    int count = 0;
    for (final m in all) {
      final e = Expense.fromMap(m);
      if (e.isSettled && e.settledAt != null &&
          now.difference(e.settledAt!).inHours >= 24) {
        count += await deleteExpense(e.id!);
      }
    }
    return count;
  }
}
