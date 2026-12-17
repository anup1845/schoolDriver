import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/dependencies.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
  );

  final dependencies = await AppDependencies.create();
  // Before any screen: this start may have no screen at all (Android boot,
  // watchdog, app swiped away; iOS relaunch for a location change).
  unawaited(dependencies.resumer.resumeIfNeeded());
  runApp(SchoolDriverApp(dependencies: dependencies));
}
