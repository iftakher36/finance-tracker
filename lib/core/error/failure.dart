import 'package:equatable/equatable.dart';

/// Minimal failure types for Either error channel.
abstract class Failure extends Equatable implements Exception {
  const Failure({this.message = 'Something went wrong'});

  final String message;

  @override
  List<Object?> get props => [message];
}

final class CacheFailure extends Failure {
  const CacheFailure([String message = 'Local storage error']) : super(message: message);
}

final class SyncFailure extends Failure {
  const SyncFailure([String message = 'Sync failed']) : super(message: message);
}
