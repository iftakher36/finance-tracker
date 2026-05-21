import 'package:spend_arc/core/error/failure.dart';
import 'package:spend_arc/core/result/either.dart';

abstract class UseCase<Result, Params> {
  Future<Either<Failure, Result>> call(Params params);
}

class NoParams {
  const NoParams();
}
