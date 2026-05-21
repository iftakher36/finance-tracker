import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' show join;
import 'package:spend_arc/app/spend_arc_app.dart';
import 'package:spend_arc/core/di/service_locator.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Directory dir;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('spend_arc_widget');
    await setupServiceLocator(databasePathOverride: join(dir.path, 'widget_test.sqlite'));
  });

  tearDown(() async {
    await resetServiceLocator();
    dir.deleteSync(recursive: true);
  });

  testWidgets('dashboard app bar says SpendArc', (tester) async {
    await tester.pumpWidget(const SpendArcApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('SpendArc'), findsOneWidget);
  });

  testWidgets('tap FAB to see Add spend sheet', (tester) async {
    await tester.pumpWidget(const SpendArcApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Add spend'), findsOneWidget);
  });
}
