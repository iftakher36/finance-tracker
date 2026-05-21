import 'package:equatable/equatable.dart';

/// Minimal functional [Either] without extra deps.
sealed class Either<L, R> extends Equatable {
  const Either();

  T fold<T>(T Function(L l) left, T Function(R r) right);

  @override
  List<Object?> get props => [];
}

final class Left<L, R> extends Either<L, R> {
  const Left(this.value);

  final L value;

  @override
  T fold<T>(T Function(L l) left, T Function(R r) right) => left(value);

  @override
  List<Object?> get props => [value];
}

final class Right<L, R> extends Either<L, R> {
  const Right(this.value);

  final R value;

  @override
  T fold<T>(T Function(L l) left, T Function(R r) right) => right(value);

  @override
  List<Object?> get props => [value];
}
