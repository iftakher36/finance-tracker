import 'package:spend_arc/app/spend_arc_app.dart';
import 'package:spend_arc/core/di/service_locator.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await setupServiceLocator();

  runApp(const SpendArcApp());
}
