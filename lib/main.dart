import 'package:flutter/material.dart';
import 'package:safo/app.dart';
import 'package:safo/di/injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  await initializeSubscriptions();
  runApp(const SafoApp());
}
