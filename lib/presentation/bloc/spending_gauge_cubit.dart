import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spend_arc/data/datasources/budget_preferences.dart';
import 'package:spend_arc/domain/entities/spending_transaction.dart';
import 'package:spend_arc/domain/value_objects/spending_money_input.dart';
import 'package:spend_arc/presentation/bloc/transactions/transactions_bloc.dart';

final class SpendingGaugeState extends Equatable {
  const SpendingGaugeState({
    required this.weekSpend,
    required this.budget,
    required this.arcRatio,
    required this.spark7,
  });

  final double weekSpend;
  /// `null` until the user sets a pacing cap — no fabricated default budget.
  final double? budget;
  final double arcRatio;
  final List<double> spark7;

  factory SpendingGaugeState.fromTransactions(
    TransactionsState txs, {
    double? budget,
  }) {
    final series = SpendingStats.sparkSevenDaysUtc(txs.active);
    final weekSum = txs.active.fold<double>(0, (p, e) => p + e.amount);
    if (budget == null) {
      return SpendingGaugeState(
        weekSpend: weekSum,
        budget: null,
        arcRatio: 0.0,
        spark7: series,
      );
    }
    final safeBudget =
        budget < BudgetPreferences.minimumWeeklyBudget ? BudgetPreferences.minimumWeeklyBudget : budget;
    final ratio = weekSum <= 0 ? 0.0 : (weekSum / safeBudget).clamp(0.0, 1.05).toDouble();
    return SpendingGaugeState(weekSpend: weekSum, budget: safeBudget, arcRatio: ratio, spark7: series);
  }

  @override
  List<Object?> get props => [weekSpend, budget, arcRatio, spark7];
}

/// Stateless helpers for chart + gauges (easily unit tested).
abstract final class SpendingStats {
  /// Bucket model: index 0 = start day (six days behind today UTC), …, index 6 = today UTC.
  static List<double> sparkSevenDaysUtc(List<SpendingTransaction> items) {
    final now = DateTime.now().toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);
    final start = today.subtract(const Duration(days: 6));
    final buckets = List<double>.filled(7, 0);
    for (final t in items) {
      final d = DateTime.utc(t.occurredAt.year, t.occurredAt.month, t.occurredAt.day);
      if (d.isBefore(start)) continue;
      if (d.isAfter(today)) continue;
      final idx = d.difference(start).inDays;
      if (idx < 0 || idx >= buckets.length) continue;
      buckets[idx] += t.amount;
    }
    return buckets;
  }

  /// Tolerance compares for rebuilding spark charts only.
  static bool sparkSeriesNearlyEqual(List<double> a, List<double> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if ((a[i] - b[i]).abs() > .0001) return false;
    }
    return true;
  }
}

final class SpendingGaugeCubit extends Cubit<SpendingGaugeState> {
  SpendingGaugeCubit(
    this.transactionsBloc, {
    required BudgetPreferences budgetPreferences,
  }) : _budgetPrefs = budgetPreferences,
        super(
          SpendingGaugeState.fromTransactions(
            transactionsBloc.state,
            budget: budgetPreferences.readWeeklyBudget(),
          ),
        ) {
    _weeklyBudgetCap = budgetPreferences.readWeeklyBudget();
    _subscription = transactionsBloc.stream.listen(_onTxn);
    _onTxn(transactionsBloc.state);
  }

  final TransactionsBloc transactionsBloc;
  final BudgetPreferences _budgetPrefs;
  double? _weeklyBudgetCap;

  late final StreamSubscription<TransactionsState> _subscription;

  void _onTxn(TransactionsState s) =>
      emit(SpendingGaugeState.fromTransactions(s, budget: _weeklyBudgetCap));

  /// Persist and refresh gauge pacing versus the ceiling.
  void setWeeklyBudget(double amount) {
    final next = amount < BudgetPreferences.minimumWeeklyBudget ? BudgetPreferences.minimumWeeklyBudget : amount;
    _weeklyBudgetCap = next;
    unawaited(_budgetPrefs.writeWeeklyBudget(next));
    _onTxn(transactionsBloc.state);
  }

  /// Validates raw weekly budget entry; parsing + thresholds stay out of widgets.
  WeeklyBudgetSubmission submitWeeklyBudgetRaw(String raw) {
    final parsed = SpendingMoneyInput.parseLoose(raw);
    if (parsed == null || parsed < BudgetPreferences.minimumWeeklyBudget) {
      return WeeklyBudgetRejected(BudgetPreferences.minimumWeeklyBudget);
    }
    setWeeklyBudget(parsed);
    return const WeeklyBudgetApplied();
  }

  static double get minimumWeeklyBudget => BudgetPreferences.minimumWeeklyBudget;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}

sealed class WeeklyBudgetSubmission {
  const WeeklyBudgetSubmission();
}

final class WeeklyBudgetApplied extends WeeklyBudgetSubmission {
  const WeeklyBudgetApplied();
}

final class WeeklyBudgetRejected extends WeeklyBudgetSubmission {
  const WeeklyBudgetRejected(this.minimumAllowed);

  /// Smallest pacing ceiling the gauge allows (surface as copy in the view).
  final double minimumAllowed;
}
