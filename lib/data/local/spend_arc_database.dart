import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

abstract final class SpendArcDatabase {
  SpendArcDatabase._();

  static const kvTable = 'kv_store';
  static const spendsTable = 'spending_transactions';

  static Future<String> defaultFilePath() async {
    final dir = await getDatabasesPath();
    return p.join(dir, 'spend_arc.db');
  }

  static Future<Database> open(String path) {
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE $spendsTable (
            id TEXT PRIMARY KEY NOT NULL,
            note TEXT NOT NULL,
            amount REAL NOT NULL,
            occurred_at TEXT NOT NULL
          )
          ''');
        await db.execute('''
          CREATE TABLE $kvTable (
            key TEXT PRIMARY KEY NOT NULL,
            value REAL
          )
          ''');
      },
    );
  }
}
