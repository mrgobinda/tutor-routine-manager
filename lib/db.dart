import 'dart:convert';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// One SQLite table per collection: (id TEXT PRIMARY KEY, data TEXT JSON).
class Db {
  static Database? _db;
  static const cols = [
    'batches', 'students', 'feePayments', 'attendanceLogs', 'batchNotes',
    'examScores', 'reminders', 'beforeLeavingItems', 'settings'
  ];

  static Future<Database> get db async => _db ??= await openDatabase(
        join(await getDatabasesPath(), 'tutor_routine.db'),
        version: 1,
        onCreate: (d, v) async {
          for (final c in cols) {
            await d.execute('CREATE TABLE $c(id TEXT PRIMARY KEY, data TEXT NOT NULL)');
          }
        },
      );

  static Future<List<Map<String, dynamic>>> all(String c) async {
    final rows = await (await db).query(c, orderBy: 'rowid');
    return rows.map((r) => Map<String, dynamic>.from(jsonDecode(r['data'] as String))).toList();
  }

  static Future<void> put(String c, Map<String, dynamic> m) async {
    final d = await db;
    final j = jsonEncode(m);
    final n = await d.update(c, {'data': j}, where: 'id=?', whereArgs: [m['id']]);
    if (n == 0) await d.insert(c, {'id': m['id'], 'data': j});
  }

  static Future<void> del(String c, String id) async =>
      (await db).delete(c, where: 'id=?', whereArgs: [id]);

  static Future<void> clearAll() async {
    final d = await db;
    for (final c in cols) {
      await d.delete(c);
    }
  }

  static Future<void> replaceAll(Map<String, dynamic> data) async {
    await clearAll();
    for (final c in cols) {
      for (final e in (data[c] as List? ?? [])) {
        await put(c, Map<String, dynamic>.from(e as Map));
      }
    }
  }
}
