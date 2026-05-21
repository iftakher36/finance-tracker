import 'package:equatable/equatable.dart';

final class SpendingTransaction extends Equatable {
  const SpendingTransaction({
    required this.id,
    required this.note,
    required this.amount,
    required this.occurredAt,
  });

  final String id;
  final String note;
  /// Positive number (spend).
  final double amount;
  final DateTime occurredAt;

  @override
  List<Object?> get props => [id, note, amount, occurredAt];
}
