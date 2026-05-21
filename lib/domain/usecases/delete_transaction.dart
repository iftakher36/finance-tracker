import 'package:spend_arc/core/error/failure.dart';
import 'package:spend_arc/core/result/either.dart';
import 'package:spend_arc/core/usecase/usecase.dart';
import 'package:spend_arc/domain/repositories/spending_repository.dart';

final class DeleteTransactionId {
  const DeleteTransactionId(this.id);

  final String id;
}

final class DeleteTransaction implements UseCase<SpendOk, DeleteTransactionId> {
  DeleteTransaction(this._repository);

  final SpendingRepository _repository;

  @override
  Future<Either<Failure, SpendOk>> call(DeleteTransactionId params) =>
      _repository.deleteTransaction(params.id);
}
