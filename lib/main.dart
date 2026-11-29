import 'dart:async';
import 'package:flutter/material.dart';
import 'app/app.dart';
import 'app/app_dependencies.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = AppDependencies.production();
  runApp(FloodAiApp(dependencies: dependencies));
  unawaited(dependencies.session.restore());
  unawaited(dependencies.gallery.recover());
}
