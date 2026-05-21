import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spend_arc/presentation/formatting/money_amount_input_formatter.dart';
import 'package:spend_arc/presentation/formatting/money_field_display.dart';
import 'package:spend_arc/presentation/bloc/spending_gauge_cubit.dart';
import 'package:spend_arc/presentation/bloc/transactions/transactions_bloc.dart';
import 'package:spend_arc/presentation/widgets/particle_burst.dart';
import 'package:spend_arc/presentation/widgets/spending_arc_gauge.dart';
import 'package:spend_arc/presentation/widgets/spending_scratch_line_chart.dart';
import 'package:spend_arc/presentation/widgets/spend_pulse_shader_tint.dart';
import 'package:spend_arc/presentation/widgets/spring_swipe_expense_tile.dart';
final class SpendDashboardPage extends StatefulWidget {
  const SpendDashboardPage({super.key});

  @override
  State<SpendDashboardPage> createState() => _SpendDashboardPageState();
}

final class _SpendDashboardPageState extends State<SpendDashboardPage> {
  final GlobalKey _stackKey = GlobalKey(debugLabel: 'spend_dashboard_stack');

  /// Local-space anchor for particle burst; driven by [ValueNotifier].
  final ValueNotifier<Offset?> _burstLocal = ValueNotifier<Offset?>(null);

  @override
  void dispose() {
    _burstLocal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaffoldMessenger(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('SpendArc'),
          actions: [
            IconButton(
              tooltip: 'Set weekly budget',
              icon: const Icon(Icons.account_balance_wallet_outlined),
              onPressed: () => _promptWeeklyBudget(context),
            ),
            BlocBuilder<TransactionsBloc, TransactionsState>(
              buildWhen: (p, c) => p.syncing != c.syncing || p.loading != c.loading,
              builder: (context, txnState) {
                return IconButton(
                  tooltip:
                      'Background sync consolidates SQLite through the isolate merger (offline-only)',
                  onPressed: txnState.syncing || txnState.loading ? null : () => _sync(context),
                  icon: txnState.syncing
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                      : const Icon(Icons.sync_alt_rounded),
                );
              },
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => _promptQuickSpend(context),
          child: const Icon(Icons.add),
        ),
        body: BlocListener<TransactionsBloc, TransactionsState>(
          listenWhen: (p, c) => c.inputFeedback != p.inputFeedback && c.inputFeedback != null,
          listener: (context, state) {
            final messenger = ScaffoldMessenger.maybeOf(context);
            if (messenger == null || state.inputFeedback == null) return;
            messenger
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  behavior: SnackBarBehavior.floating,
                  content: Text(state.inputFeedback!),
                ),
              );
            context.read<TransactionsBloc>().add(const TransactionsInputFeedbackConsumed());
          },
          child: BlocListener<TransactionsBloc, TransactionsState>(
            listenWhen: (p, c) => c.rollbackMessage != null && c.rollbackMessage != p.rollbackMessage,
            listener: (context, txnState) {
              final messenger = ScaffoldMessenger.maybeOf(context);
              if (txnState.rollbackMessage == null || messenger == null) return;

              messenger
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    behavior: SnackBarBehavior.floating,
                    content: Text('Rolled back: ${txnState.rollbackMessage}'),
                  ),
                );
            },
            child: RefreshIndicator.adaptive(
            onRefresh: () async => _sync(context),
            child: LayoutBuilder(
              builder: (context, viewport) {
                return Stack(
                  key: _stackKey,
                  clipBehavior: Clip.none,
                  children: [
                    ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
                      children: [
                        BlocSelector<TransactionsBloc, TransactionsState, bool>(
                          selector: (s) => s.loading && s.active.isEmpty,
                          builder: (ctx, shimmer) =>
                              shimmer ? const LinearProgressIndicator(minHeight: 3) : const SizedBox.shrink(),
                        ),
                        BlocBuilder<SpendingGaugeCubit, SpendingGaugeState>(
                          buildWhen: (p, c) =>
                              !SpendingStats.sparkSeriesNearlyEqual(p.spark7, c.spark7) ||
                              (p.weekSpend - c.weekSpend).abs() > .001 ||
                              (p.arcRatio - c.arcRatio).abs() > .0001 ||
                              p.budget != c.budget,
                          builder: (context, gauge) => Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SpendPulseShaderTint(
                                child: SpendingArcGauge(
                                  valueClamped: gauge.arcRatio.clamp(0, 2),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Week spend ${gauge.weekSpend.toStringAsFixed(2)} '
                                '/ weekly budget ${gauge.budget == null ? '—' : MoneyFieldDisplay.forCaption(gauge.budget!)} '
                                '(spark line: last seven days)\nTap the wallet icon to change budget.',
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              SpendingScratchLineChart(points: gauge.spark7),
                              const Divider(height: 28),
                              const Text(
                                'Transactions',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                        BlocBuilder<TransactionsBloc, TransactionsState>(
                          buildWhen: (p, c) => !c.sameActiveOrderingAs(p) || p.loading != c.loading,
                          builder: (context, txnState) {
                            if (!txnState.loading && txnState.active.isEmpty) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 28),
                                child: Column(
                                  children: const [
                                    Icon(Icons.savings_rounded),
                                    SizedBox(height: 10),
                                    Text(
                                      'No spends logged yet.',
                                      style: TextStyle(fontWeight: FontWeight.w700),
                                      textAlign: TextAlign.center,
                                    ),
                                    SizedBox(height: 6),
                                    Text(
                                      'Tap + to log a spend. Swipe left on a row to delete.',
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              );
                            }
                            final items = txnState.active;
                            return ListView.builder(
                              padding: EdgeInsets.zero,
                              physics: const NeverScrollableScrollPhysics(),
                              shrinkWrap: true,
                              itemCount: items.length,
                              itemBuilder: (_, i) {
                                final t = items[i];

                                final dismissStretch = -(viewport.maxWidth.clamp(260, 1200).toDouble());

                                return Semantics(
                                  label: 'spend:${t.note}',
                                  child: SpringSwipeExpenseTile(
                                    dismissTravel: dismissStretch,
                                    onBurstAnchor: (global) => _igniteBurstParticles(global),
                                    onCommittedDelete: () async {
                                      context.read<TransactionsBloc>().add(
                                            TransactionsTxnDeleteRequested(t.id),
                                          );
                                    },
                                    child: Card(
                                      margin: const EdgeInsets.symmetric(vertical: 6),
                                      child: ListTile(
                                        title: Text(t.note.isEmpty ? 'Untagged spend' : t.note),
                                        subtitle: Text('${t.occurredAt.toLocal()}'),
                                        trailing: Text(
                                          '\$${t.amount.toStringAsFixed(2)}',
                                          style: const TextStyle(fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ),
                    ValueListenableBuilder<Offset?>(
                      valueListenable: _burstLocal,
                      builder: (_, burst, _) {
                        if (burst == null) return const SizedBox.shrink();
                        return Positioned.fill(
                          child: ParticleBurstSpark(
                            anchor: burst,
                            onFinished: () => _burstLocal.value = null,
                          ),
                        );
                      },
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ),
    );
  }

  Future<void> _promptWeeklyBudget(BuildContext context) async {
    final cubit = context.read<SpendingGaugeCubit>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return _WeeklyBudgetSheetBody(
          initialBudget: cubit.state.budget,
          onCommitted: () => Navigator.of(sheetContext).pop(),
        );
      },
    );
  }

  Future<void> _promptQuickSpend(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return _QuickSpendSheetBody(
          onDismiss: () => Navigator.of(sheetContext).pop(),
        );
      },
    );
  }

  Future<void> _sync(BuildContext context) async {
    context.read<TransactionsBloc>().add(const TransactionsSyncRequested());
  }

  void _igniteBurstParticles(Offset globalAnchor) {
    final renderObject = _stackKey.currentContext?.findRenderObject();
    if (renderObject is RenderBox) {
      final anchor = renderObject.globalToLocal(globalAnchor);
      _burstLocal.value = anchor;
    }
  }
}

final class _WeeklyBudgetSheetBody extends StatefulWidget {
  const _WeeklyBudgetSheetBody({
    required this.initialBudget,
    required this.onCommitted,
  });

  final double? initialBudget;
  final VoidCallback onCommitted;

  @override
  State<_WeeklyBudgetSheetBody> createState() => _WeeklyBudgetSheetBodyState();
}

final class _WeeklyBudgetSheetBodyState extends State<_WeeklyBudgetSheetBody> {
  late final TextEditingController _budgetCtrl;

  @override
  void initState() {
    super.initState();
    _budgetCtrl = TextEditingController(
      text: widget.initialBudget == null ? '' : MoneyFieldDisplay.forPrimaryInput(widget.initialBudget!),
    );
  }

  @override
  void dispose() {
    _budgetCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final minLabel = SpendingGaugeCubit.minimumWeeklyBudget.round().toString();

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 4,
        bottom: mq.viewInsets.bottom + mq.padding.bottom + 20,
      ),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Weekly budget',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Used for gauge pacing versus total spend logged this period.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _budgetCtrl,
              decoration: InputDecoration(labelText: 'Amount ($minLabel+)'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: MoneyAmountInputFormatter.formatters,
              autofocus: true,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                final submission = context.read<SpendingGaugeCubit>().submitWeeklyBudgetRaw(_budgetCtrl.text);
                switch (submission) {
                  case WeeklyBudgetApplied():
                    widget.onCommitted();
                  case WeeklyBudgetRejected(:final minimumAllowed):
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Enter a weekly budget of at least ${MoneyFieldDisplay.forCaption(minimumAllowed)}.',
                        ),
                      ),
                    );
                }
              },
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
  }
}

final class _QuickSpendSheetBody extends StatefulWidget {
  const _QuickSpendSheetBody({required this.onDismiss});

  final VoidCallback onDismiss;

  @override
  State<_QuickSpendSheetBody> createState() => _QuickSpendSheetBodyState();
}

final class _QuickSpendSheetBodyState extends State<_QuickSpendSheetBody> {
  late final TextEditingController _noteCtrl;
  late final TextEditingController _amtCtrl;
  late final int _txnCountBaseline;

  @override
  void initState() {
    super.initState();
    _noteCtrl = TextEditingController();
    _amtCtrl = TextEditingController();
    _txnCountBaseline = context.read<TransactionsBloc>().state.active.length;
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    _amtCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);

    return BlocListener<TransactionsBloc, TransactionsState>(
      listenWhen: (p, c) =>
          !c.loading &&
          c.inputFeedback == null &&
          p.active.length == _txnCountBaseline &&
          c.active.length == _txnCountBaseline + 1,
      listener: (_, __) => widget.onDismiss(),
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 4,
          bottom: mq.viewInsets.bottom + mq.padding.bottom + 20,
        ),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Add spend',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _noteCtrl,
                decoration: const InputDecoration(labelText: 'Note'),
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _amtCtrl,
                decoration: const InputDecoration(labelText: 'Amount'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: MoneyAmountInputFormatter.formatters,
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () {
                  context.read<TransactionsBloc>().add(
                        TransactionsQuickSpendSubmitted(
                          rawNote: _noteCtrl.text,
                          rawAmount: _amtCtrl.text,
                        ),
                      );
                },
                child: const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
