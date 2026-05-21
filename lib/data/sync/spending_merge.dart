import 'dart:isolate';

import 'package:spend_arc/domain/entities/spending_transaction.dart';

typedef JsonMap = Map<String, dynamic>;

/// Top-level for [Isolate.run] — merges snapshots by id; remote overrides clashes.
List<JsonMap> mergeSpendingSnapshots(List<JsonMap> local, List<JsonMap> remote) {
  final byId = <String, JsonMap>{};
  for (final r in remote) {
    final id = r['id'] as String?;
    if (id == null) continue;
    byId[id] = r;
  }
  for (final l in local) {
    final id = l['id'] as String?;
    if (id == null || byId.containsKey(id)) continue;
    byId[id] = l;
  }
  final merged = byId.values.toList();
  merged.sort((a, b) {
    final ta = DateTime.tryParse(a['occurredAt'] as String? ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);
    final tb = DateTime.tryParse(b['occurredAt'] as String? ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);
    return tb.compareTo(ta);
  });
  return merged;
}

Future<List<JsonMap>> mergeSnapshotsInIsolate(
  List<JsonMap> localRaw,
  List<JsonMap> remoteRaw,
) {
  final localClone = List<JsonMap>.from(localRaw.map((e) => Map<String, dynamic>.from(e)));
  final remoteClone = List<JsonMap>.from(remoteRaw.map((e) => Map<String, dynamic>.from(e)));
  return Isolate.run(() => mergeSpendingSnapshots(localClone, remoteClone));
}

extension SpendingMaps on SpendingTransaction {
  JsonMap toJson() =>
      {'id': id, 'note': note, 'amount': amount, 'occurredAt': occurredAt.toIso8601String()};
}

JsonMap spendingToJson(SpendingTransaction t) => {
      'id': t.id,
      'note': t.note,
      'amount': t.amount,
      'occurredAt': t.occurredAt.toIso8601String(),
    };

SpendingTransaction spendingFromJson(JsonMap json) => SpendingTransaction(
      id: json['id'] as String,
      note: json['note'] as String? ?? '',
      amount: (json['amount'] as num).toDouble(),
      occurredAt: DateTime.parse(json['occurredAt'] as String),
    );
