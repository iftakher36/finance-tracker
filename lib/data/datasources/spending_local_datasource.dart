import 'package:sqflite/sqflite.dart';
import 'package:spend_arc/core/error/failure.dart';
import 'package:spend_arc/data/local/spend_arc_database.dart';
import 'package:spend_arc/data/sync/spending_merge.dart';

abstract class SpendingLocalDataSource {
  Future<List<JsonMap>> readAll();

  Future<Failure?> writeAll(List<JsonMap> items);

  Future<Failure?> upsert(JsonMap raw);

  Future<Failure?> deleteById(String id);
}

final class SqfliteSpendingLocalDataSource implements SpendingLocalDataSource {
  SqfliteSpendingLocalDataSource(this._db);

  final Database _db;

  String get _t => SpendArcDatabase.spendsTable;

  JsonMap _rowToJson(Map<String, Object?> r) => {
        'id': r['id'],
        'note': r['note'],
        'amount': r['amount'],
        'occurredAt': r['occurred_at'],
      };

  Future<List<JsonMap>> _readOrdered() async {
    final rows = await _db.query(
      _t,
      orderBy: 'datetime(occurred_at) DESC',
    );
    return rows.map(_rowToJson).toList(growable: false);
  }

  @override
  Future<List<JsonMap>> readAll() => _readOrdered();

  @override
  Future<Failure?> writeAll(List<JsonMap> items) async {
    try {
      await _db.transaction((txn) async {
        await txn.delete(_t);
        for (final raw in items) {
          await txn.insert(
            _t,
            {
              'id': raw['id'] as String,
              'note': (raw['note'] as String?) ?? '',
              'amount': raw['amount'] as num,
              'occurred_at': raw['occurredAt'] as String,
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      });
      return null;
    } catch (_) {
      return const CacheFailure();
    }
  }

  @override
  Future<Failure?> upsert(JsonMap raw) async {
    try {
      await _db.insert(
        _t,
        {
          'id': raw['id'] as String,
          'note': (raw['note'] as String?) ?? '',
          'amount': raw['amount'] as num,
          'occurred_at': raw['occurredAt'] as String,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return null;
    } catch (_) {
      return const CacheFailure();
    }
  }

  @override
  Future<Failure?> deleteById(String id) async {
    try {
      await _db.delete(_t, where: 'id = ?', whereArgs: [id]);
      return null;
    } catch (_) {
      return const CacheFailure();
    }
  }
}
