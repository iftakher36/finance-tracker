part of 'transactions_bloc.dart';

sealed class TransactionsEvent extends Equatable {
  const TransactionsEvent();

  @override
  List<Object?> get props => [];
}

final class TransactionsLoadRequested extends TransactionsEvent {
  const TransactionsLoadRequested();
}

final class TransactionsSyncRequested extends TransactionsEvent {
  const TransactionsSyncRequested();
}

final class TransactionsTxnAdded extends TransactionsEvent {
  const TransactionsTxnAdded({required this.note, required this.amount});

  final String note;
  final double amount;

  @override
  List<Object?> get props => [note, amount];
}

final class TransactionsQuickSpendSubmitted extends TransactionsEvent {
  const TransactionsQuickSpendSubmitted({
    required this.rawNote,
    required this.rawAmount,
  });

  final String rawNote;
  final String rawAmount;

  @override
  List<Object?> get props => [rawNote, rawAmount];
}

final class TransactionsInputFeedbackConsumed extends TransactionsEvent {
  const TransactionsInputFeedbackConsumed();
}

final class TransactionsTxnDeleteRequested extends TransactionsEvent {
  const TransactionsTxnDeleteRequested(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}
