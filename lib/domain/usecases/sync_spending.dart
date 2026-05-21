import 'package:spend_arc/core/error/failure.dart';
import 'package:spend_arc/core/result/either.dart';
import 'package:spend_arc/core/usecase/usecase.dart';
import 'package:spend_arc/domain/repositories/spending_repository.dart';

final class SyncSpending implements UseCase<SpendOk, NoParams> {
  SyncSpending(this._repository);

  final SpendingRepository _repository;

  @override
  Future<Either<Failure, SpendOk>> call(NoParams params) =>
      _repository.backgroundSync();
}
