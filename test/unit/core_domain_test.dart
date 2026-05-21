import 'package:flutter_test/flutter_test.dart';
import 'package:spend_arc/core/error/failure.dart';
import 'package:spend_arc/core/result/either.dart';
import 'package:spend_arc/data/datasources/budget_preferences.dart';
import 'package:spend_arc/data/sync/spending_merge.dart';
import 'package:spend_arc/domain/entities/spending_transaction.dart';
import 'package:spend_arc/domain/value_objects/spending_money_input.dart';
import 'package:spend_arc/presentation/bloc/spending_gauge_cubit.dart';
import 'package:spend_arc/presentation/bloc/transactions/transactions_bloc.dart';

void main() {
  test('Either hands you the failure message or the value', () {
    final bad = Left<Failure, int>(CacheFailure('cache'));
    expect(bad.fold((f) => f.message, (_) => ''), 'cache');

    final good = Right<Failure, int>(7);
    expect(good.fold((_) => '', (n) => n), 7);
  });

  test('Money strings with junk spacing still parse', () {
    expect(SpendingMoneyInput.parseLoose('  12,34.5 '), 1234.5);
    expect(SpendingMoneyInput.parseLoose('nope'), isNull);
  });

  test('Merge picks remote fields when ids line up', () {
    final out = mergeSpendingSnapshots(
      [_row(note: 'local', amount: 10, iso: '2026-05-01T00:00:00.000Z')],
      [_row(note: 'remote', amount: 99, iso: '2026-05-02T00:00:00.000Z')],
    );
    expect(out.single['note'], 'remote');
    expect(out.single['amount'], 99.0);
  });

  test('Last-seven-days chart gets one bump on each booked day', () {
    final anchor = DateTime.utc(2026, 5, 21, 15);
    final week = SpendingStats.sparkSevenDaysUtc([
      SpendingTransaction(id: 'a', note: 'a', amount: 2, occurredAt: anchor.subtract(const Duration(days: 6))),
      SpendingTransaction(id: 'b', note: 'b', amount: 5, occurredAt: anchor),
    ]);
    expect(week.length, 7);
    expect(week.first, 2);
    expect(week.last, 5);
  });

  group('Weekly budget gauge', () {
    test('no saved budget → pacing is off until you set one', () {
      final idle = SpendingGaugeState.fromTransactions(_empty());
      expect(idle.budget, isNull);
      expect(idle.arcRatio, 0);

      final drifting = SpendingGaugeState.fromTransactions(
        _oneTxn(_spend(amount: 260, dayUtc: DateTime.utc(2026, 5, 21))),
      );
      expect(drifting.budget, isNull);
      expect(drifting.arcRatio, 0);
    });

    test('ratio is roughly spend divided by ceiling', () {
      final oneSale = _oneTxn(_spend(amount: 260, dayUtc: DateTime.utc(2026, 5, 21)));
      expect(SpendingGaugeState.fromTransactions(oneSale, budget: 520).arcRatio, closeTo(0.5, 1e-4));
    });

    test('weirdly small ceilings snap up; blowing the cap trims the needle', () {
      final oneSale = _oneTxn(_spend(amount: 50, dayUtc: DateTime.utc(2026, 5, 21)));

      final floored = SpendingGaugeState.fromTransactions(oneSale, budget: 0.2);
      expect(floored.budget, BudgetPreferences.minimumWeeklyBudget);
      expect(floored.arcRatio, 1.05);

      expect(SpendingGaugeState.fromTransactions(oneSale, budget: 20).arcRatio, 1.05);
      expect(SpendingGaugeState.fromTransactions(oneSale, budget: 100).arcRatio, closeTo(0.5, 1e-6));
    });
  });
}

Map<String, dynamic> _row({required String note, required double amount, required String iso}) => {
      'id': '1',
      'note': note,
      'amount': amount,
      'occurredAt': iso,
    };

TransactionsState _empty() =>
    const TransactionsState(active: [], loading: false, syncing: false);

TransactionsState _oneTxn(SpendingTransaction t) =>
    TransactionsState(active: [t], loading: false, syncing: false);

SpendingTransaction _spend({required double amount, required DateTime dayUtc}) =>
    SpendingTransaction(id: 'x', note: 'x', amount: amount, occurredAt: dayUtc);
