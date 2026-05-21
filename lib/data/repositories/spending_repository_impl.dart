import 'package:flutter/foundation.dart';
import 'package:spend_arc/core/error/failure.dart';
import 'package:spend_arc/core/result/either.dart';
import 'package:spend_arc/data/datasources/spending_local_datasource.dart';
import 'package:spend_arc/data/sync/spending_merge.dart';
import 'package:spend_arc/data/sync/write_queue.dart';
import 'package:spend_arc/domain/entities/spending_transaction.dart';
import 'package:spend_arc/domain/repositories/spending_repository.dart';

final class SpendingRepositoryImpl implements SpendingRepository {
  SpendingRepositoryImpl({
    required SpendingLocalDataSource local,
    required SpendingWriteQueue writeQueue,
  })  : _local = local,
        _writeQueue = writeQueue;

  final SpendingLocalDataSource _local;
  final SpendingWriteQueue _writeQueue;

  Future<Either<Failure, SpendOk>> _reconcileSnapshotsInIsolate() async {
    try {
      final localRaw = List<JsonMap>.from(await _local.readAll());
      const remoteEmpty = <JsonMap>[];
      final merged = await mergeSnapshotsInIsolate(localRaw, remoteEmpty);
      final err = await _local.writeAll(merged);
      if (err != null) return Left(err);
      return const Right(SpendOk());
    } catch (e, st) {
      debugPrintStack(stackTrace: st, label: '[SpendArc] reconcile');
      return Left(SyncFailure('Reconcile error: ${e.runtimeType}'));
    }
  }

  void _enqueueQueuedReconcile() {
    _writeQueue.enqueue(() async {
      final result = await _reconcileSnapshotsInIsolate();
      result.fold(
        (failure) => debugPrint('[SpendArc] queued reconcile failed: ${failure.message}'),
        (_) {},
      );
    });
  }

  @override
  Future<Either<Failure, List<SpendingTransaction>>> getTransactions() async {
    await Future<void>.delayed(Duration.zero);
    final raw = (await _local.readAll())
        .map((e) => Map<String, dynamic>.from(e))
        .where((m) => m['id'] != null)
        .toList(growable: false);
    return Right(raw.map(spendingFromJson).toList());
  }

  @override
  Future<Either<Failure, SpendOk>> addTransaction(SpendingTransaction t) async {
    final map = spendingToJson(t);
    final err = await _local.upsert(map);
    if (err != null) return Left(err);

    _enqueueQueuedReconcile();
    return const Right(SpendOk());
  }

  @override
  Future<Either<Failure, SpendOk>> deleteTransaction(String id) async {
    final err = await _local.deleteById(id);
    if (err != null) return Left(err);

    _enqueueQueuedReconcile();
    return const Right(SpendOk());
  }

  @override
  Future<Either<Failure, SpendOk>> backgroundSync() => _reconcileSnapshotsInIsolate();
}
