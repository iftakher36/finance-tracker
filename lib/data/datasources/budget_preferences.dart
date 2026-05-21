import 'package:sqflite/sqflite.dart';
import 'package:spend_arc/data/local/spend_arc_database.dart';

final class BudgetPreferences {
  BudgetPreferences(this._db);

  final Database _db;

  static const double minimumWeeklyBudget = 1;

  static const _keyWeekly = 'weekly_budget';

  double? _cachedWeeklyBudget;

  Future<void> hydrate() async {
    final rows = await _db.query(
      SpendArcDatabase.kvTable,
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [_keyWeekly],
      limit: 1,
    );
    if (rows.isEmpty) {
      _cachedWeeklyBudget = null;
      return;
    }
    final stored = rows.first['value'];
    if (stored is num && stored >= minimumWeeklyBudget) {
      _cachedWeeklyBudget = stored.toDouble();
    } else {
      _cachedWeeklyBudget = null;
    }
  }

  /// In-memory pacing cap synced from SQLite during [hydrate] / [writeWeeklyBudget].
  double? readWeeklyBudget() => _cachedWeeklyBudget;

  Future<void> writeWeeklyBudget(double value) async {
    final safe = value < minimumWeeklyBudget ? minimumWeeklyBudget : value;
    await _db.insert(
      SpendArcDatabase.kvTable,
      {'key': _keyWeekly, 'value': safe},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _cachedWeeklyBudget = safe;
  }
}
