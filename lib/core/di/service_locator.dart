import 'package:get_it/get_it.dart';
import 'package:sqflite/sqflite.dart';
import 'package:spend_arc/data/datasources/budget_preferences.dart';
import 'package:spend_arc/data/datasources/spending_local_datasource.dart';
import 'package:spend_arc/data/local/spend_arc_database.dart';
import 'package:spend_arc/data/repositories/spending_repository_impl.dart';
import 'package:spend_arc/data/sync/write_queue.dart';
import 'package:spend_arc/domain/repositories/spending_repository.dart';
import 'package:spend_arc/domain/usecases/add_transaction.dart';
import 'package:spend_arc/domain/usecases/delete_transaction.dart';
import 'package:spend_arc/domain/usecases/get_transactions.dart';
import 'package:spend_arc/domain/usecases/sync_spending.dart';

final GetIt sl = GetIt.instance;

/// Opens SQLite (defaults to documents dir). Call [databasePathOverride] only from tests after `sqfliteFfiInit()`.
Future<void> setupServiceLocator({String? databasePathOverride}) async {
  final path = databasePathOverride ?? await SpendArcDatabase.defaultFilePath();
  final db = await SpendArcDatabase.open(path);

  final budgetPrefs = BudgetPreferences(db);
  await budgetPrefs.hydrate();

  sl
    ..registerSingleton<Database>(db)
    ..registerSingleton<BudgetPreferences>(budgetPrefs)
    ..registerLazySingleton<SpendingWriteQueue>(SpendingWriteQueue.new)
    ..registerLazySingleton<SpendingLocalDataSource>(() => SqfliteSpendingLocalDataSource(sl()))
    ..registerLazySingleton<SpendingRepository>(() => SpendingRepositoryImpl(local: sl(), writeQueue: sl()))
    ..registerLazySingleton<GetTransactions>(() => GetTransactions(sl()))
    ..registerLazySingleton<AddTransaction>(() => AddTransaction(sl()))
    ..registerLazySingleton<DeleteTransaction>(() => DeleteTransaction(sl()))
    ..registerLazySingleton<SyncSpending>(() => SyncSpending(sl()));
}

/// Test helper: closes DB handle then resets GetIt registrations.
Future<void> resetServiceLocator() async {
  if (sl.isRegistered<Database>()) {
    await sl<Database>().close();
  }
  await sl.reset();
}
