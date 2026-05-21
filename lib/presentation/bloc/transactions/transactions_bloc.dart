import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spend_arc/core/usecase/usecase.dart';
import 'package:spend_arc/domain/entities/spending_transaction.dart';
import 'package:spend_arc/domain/usecases/add_transaction.dart';
import 'package:spend_arc/domain/usecases/delete_transaction.dart';
import 'package:spend_arc/domain/usecases/get_transactions.dart';
import 'package:spend_arc/domain/usecases/sync_spending.dart';
import 'package:spend_arc/domain/value_objects/spending_money_input.dart';

part 'transactions_event.dart';
part 'transactions_state.dart';

abstract final class TransactionsFormFeedback {
  static const invalidQuickSpendAmount = 'Enter a valid positive amount.';
}

final class TransactionsBloc extends Bloc<TransactionsEvent, TransactionsState> {
  TransactionsBloc({
    required GetTransactions getTransactions,
    required AddTransaction addTransaction,
    required DeleteTransaction deleteTransaction,
    required SyncSpending syncSpending,
    bool autoBootstrap = true,
  })  : _getTransactions = getTransactions,
        _addTransaction = addTransaction,
        _deleteTransaction = deleteTransaction,
        _syncSpending = syncSpending,
        super(const TransactionsState.initial()) {
    on<TransactionsLoadRequested>(_onLoad);
    on<TransactionsSyncRequested>(_onSync);
    on<TransactionsTxnAdded>(_onAdd);
    on<TransactionsQuickSpendSubmitted>(_onQuickSpendSubmitted);
    on<TransactionsInputFeedbackConsumed>(_onInputFeedbackConsumed);
    on<TransactionsTxnDeleteRequested>(_onDelete);
    if (autoBootstrap) {
      Future.microtask(() => add(const TransactionsLoadRequested()));
    }
  }

  final GetTransactions _getTransactions;
  final AddTransaction _addTransaction;
  final DeleteTransaction _deleteTransaction;
  final SyncSpending _syncSpending;

  Future<void> _onLoad(
    TransactionsLoadRequested event,
    Emitter<TransactionsState> emit,
  ) async {
    emit(state.copyWith(loading: true, clearRollback: true));
    await _reloadFromStore(emit);
  }

  Future<void> _reloadFromStore(Emitter<TransactionsState> emit) async {
    final either = await _getTransactions.call(const NoParams());
    emit(
      either.fold(
        (f) => TransactionsState(
          active: [],
          loading: false,
          rollbackMessage: f.message,
          syncing: false,
        ),
        (items) => TransactionsState(
          active: items,
          loading: false,
          rollbackMessage: null,
          syncing: false,
        ),
      ),
    );
  }

  Future<void> _onSync(
    TransactionsSyncRequested event,
    Emitter<TransactionsState> emit,
  ) async {
    emit(state.copyWith(syncing: true, clearRollback: true));
    await _syncSpending.call(const NoParams());
    emit(state.copyWith(syncing: false));
    await _reloadFromStore(emit);
  }

  Future<void> _onQuickSpendSubmitted(
    TransactionsQuickSpendSubmitted event,
    Emitter<TransactionsState> emit,
  ) async {
    final parsed = SpendingMoneyInput.parseLoose(event.rawAmount);
    if (parsed == null || parsed <= 0) {
      emit(state.copyWith(inputFeedback: TransactionsFormFeedback.invalidQuickSpendAmount));
      return;
    }
    await _commitAdd(emit, event.rawNote.trim(), parsed);
  }

  Future<void> _onAdd(
    TransactionsTxnAdded event,
    Emitter<TransactionsState> emit,
  ) async {
    await _commitAdd(emit, event.note, event.amount);
  }

  Future<void> _commitAdd(
    Emitter<TransactionsState> emit,
    String note,
    double amount,
  ) async {
    final snap = List<SpendingTransaction>.from(state.active);
    final id = '${DateTime.now().microsecondsSinceEpoch}';
    final optimistic = SpendingTransaction(
      id: id,
      note: note,
      amount: amount,
      occurredAt: DateTime.now().toUtc(),
    );
    emit(
      state.copyWith(
        active: [optimistic, ...snap],
        clearRollback: true,
        clearInputFeedback: true,
      ),
    );

    final res = await _addTransaction.call(optimistic);
    res.fold((f) {
      emit(
        TransactionsState(
          active: snap,
          loading: false,
          rollbackMessage: f.message,
          syncing: false,
        ),
      );
    }, (_) {});
  }

  void _onInputFeedbackConsumed(
    TransactionsInputFeedbackConsumed event,
    Emitter<TransactionsState> emit,
  ) {
    emit(state.copyWith(clearInputFeedback: true));
  }

  Future<void> _onDelete(
    TransactionsTxnDeleteRequested event,
    Emitter<TransactionsState> emit,
  ) async {
    final snapshot = List<SpendingTransaction>.from(state.active);
    final optimistic = snapshot.where((e) => e.id != event.id).toList();
    emit(state.copyWith(active: optimistic, clearRollback: true));

    final res = await _deleteTransaction.call(DeleteTransactionId(event.id));
    res.fold(
      (f) {
        emit(
          TransactionsState(
            active: snapshot,
            rollback: true,
            rollbackMessage: f.message,
            syncing: false,
          ),
        );
      },
      (_) {},
    );
  }
}
