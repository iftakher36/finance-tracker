part of 'transactions_bloc.dart';

final class TransactionsState extends Equatable {
  const TransactionsState({
    required this.active,
    this.loading = false,
    this.syncing = false,
    this.rollbackMessage,
    this.rollback = false,
    this.inputFeedback,
  });

  const TransactionsState.initial()
      : active = const [],
        loading = true,
        syncing = false,
        rollbackMessage = null,
        rollback = false,
        inputFeedback = null;

  final List<SpendingTransaction> active;
  final bool loading;
  final bool syncing;
  final String? rollbackMessage;
  final bool rollback;
  /// One-shot UX copy from input validation (consumer dispatches [TransactionsInputFeedbackConsumed]).
  final String? inputFeedback;

  TransactionsState copyWith({
    List<SpendingTransaction>? active,
    bool? loading,
    bool? syncing,
    String? rollbackMessage,
    bool? rollback,
    bool clearRollback = false,
    String? inputFeedback,
    bool clearInputFeedback = false,
  }) {
    return TransactionsState(
      active: active ?? this.active,
      loading: loading ?? this.loading,
      syncing: syncing ?? this.syncing,
      rollbackMessage:
          clearRollback ? null : rollbackMessage ?? this.rollbackMessage,
      rollback:
          clearRollback ? false : rollback ?? this.rollback,
      inputFeedback: clearInputFeedback ? null : inputFeedback ?? this.inputFeedback,
    );
  }

  /// Same ids top-to-bottom — avoids JSON encoding in widgets.
  bool sameActiveOrderingAs(TransactionsState other) {
    if (identical(active, other.active)) return true;
    if (active.length != other.active.length) return false;
    for (var i = 0; i < active.length; i++) {
      if (active[i].id != other.active[i].id) return false;
    }
    return true;
  }

  @override
  List<Object?> get props => [active, loading, syncing, rollbackMessage, rollback, inputFeedback];
}
