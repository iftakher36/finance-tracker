import 'package:equatable/equatable.dart';
import 'package:spend_arc/core/error/failure.dart';
import 'package:spend_arc/core/result/either.dart';
import 'package:spend_arc/domain/entities/spending_transaction.dart';

abstract class SpendingRepository {
  Future<Either<Failure, List<SpendingTransaction>>> getTransactions();

  Future<Either<Failure, SpendOk>> addTransaction(SpendingTransaction t);

  Future<Either<Failure, SpendOk>> deleteTransaction(String id);

  /// Applies the same isolate merge helper as networked sync — **remote leg is absent** for now:
  /// re-reads SQLite, merges with an empty remote snapshot for canonical ordering, persists.
  /// When a backend exists, swap in fetched rows as the remote list without redesigning callers.
  Future<Either<Failure, SpendOk>> backgroundSync();
}

/// Empty success marker (no Void type in Dart generics).
final class SpendOk extends Equatable {
  const SpendOk();

  @override
  List<Object?> get props => [];
}
