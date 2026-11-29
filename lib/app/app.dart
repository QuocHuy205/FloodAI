import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../core/theme/app_theme.dart';
import 'app_dependencies.dart';
import 'navigation/app_shell.dart';

class FloodAiApp extends StatelessWidget {
  const FloodAiApp({super.key, required this.dependencies});
  final AppDependencies dependencies;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'FloodAI',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    locale: const Locale('vi'),
    supportedLocales: const [Locale('vi')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: ListenableBuilder(
      listenable: dependencies.session,
      builder: (context, _) => AppShell(
        key: ValueKey(dependencies.session.generation),
        dependencies: dependencies,
      ),
    ),
  );
}
