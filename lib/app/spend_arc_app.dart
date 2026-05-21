import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:spend_arc/core/di/service_locator.dart';
import 'package:spend_arc/presentation/bloc/spending_gauge_cubit.dart';
import 'package:spend_arc/presentation/bloc/transactions/transactions_bloc.dart';
import 'package:spend_arc/router/spend_arc_router.dart';

final class SpendArcApp extends StatefulWidget {
  const SpendArcApp({super.key});

  @override
  State<SpendArcApp> createState() => _SpendArcAppState();
}

final class _SpendArcAppState extends State<SpendArcApp> {
  late final GoRouter _router = SpendArcRouterFactory.create();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          lazy: false,
          create: (_) => TransactionsBloc(
            getTransactions: sl(),
            addTransaction: sl(),
            deleteTransaction: sl(),
            syncSpending: sl(),
          ),
        ),
        BlocProvider(
          create: (ctx) => SpendingGaugeCubit(
            ctx.read<TransactionsBloc>(),
            budgetPreferences: sl(),
          ),
        ),
      ],
      child: MaterialApp.router(
        title: 'SpendArc',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF376BFF)),
          useMaterial3: true,
          splashFactory: InkRipple.splashFactory,
        ),
        debugShowCheckedModeBanner: false,
        routerConfig: _router,
      ),
    );
  }
}
