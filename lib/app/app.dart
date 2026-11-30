import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../core/theme/app_theme.dart';
import 'app_dependencies.dart';
import 'navigation/app_shell.dart';

class FloodAiApp extends StatefulWidget {
  const FloodAiApp({super.key, required this.dependencies});
  final AppDependencies dependencies;

  @override
  State<FloodAiApp> createState() => _FloodAiAppState();
}

class _FloodAiAppState extends State<FloodAiApp> {
  int _shellRevision = 0;
  late int _generation;
  int? _ownerId;

  void _listenToSession() {
    final session = widget.dependencies.session;
    _generation = session.generation;
    _ownerId = session.user?.id;
    session.addListener(_sessionChanged);
  }

  @override
  void initState() {
    super.initState();
    _listenToSession();
  }

  @override
  void didUpdateWidget(FloodAiApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dependencies == widget.dependencies) return;
    oldWidget.dependencies.session.removeListener(_sessionChanged);
    _listenToSession();
  }

  void _sessionChanged() {
    final session = widget.dependencies.session;
    // Guest routes contain public data and can stay open after signing in.
    // Leaving or replacing an authenticated session discards private routes.
    final reset =
        _ownerId != null &&
        (_ownerId != session.user?.id || _generation != session.generation);
    _ownerId = session.user?.id;
    _generation = session.generation;
    if (reset) setState(() => _shellRevision++);
  }

  @override
  void dispose() {
    widget.dependencies.session.removeListener(_sessionChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'FloodAI',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    locale: const Locale('vi'),
    supportedLocales: const [Locale('vi')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: AppShell(
      key: ValueKey((widget.dependencies, _shellRevision)),
      dependencies: widget.dependencies,
    ),
  );
}
