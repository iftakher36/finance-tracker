import 'package:spend_arc/core/error/failure.dart';
import 'package:spend_arc/core/result/either.dart';
import 'package:spend_arc/core/usecase/usecase.dart';
import 'package:spend_arc/domain/entities/spending_transaction.dart';
import 'package:spend_arc/domain/repositories/spending_repository.dart';

final class GetTransactions implements UseCase<List<SpendingTransaction>, NoParams> {
  GetTransactions(this._repository);

  final SpendingRepository _repository;

  @override
  Future<Either<Failure, List<SpendingTransaction>>> call(NoParams params) =>
      _repository.getTransactions();
}
