import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/browser_motion.dart';
import '../core/theme/fluid_web_theme.dart';
import '../core/theme/mobile_theme.dart';
import 'app_dependencies.dart';
import 'navigation/app_shell.dart';
import 'navigation/app_web_router.dart';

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
  late final _webRouter = AppWebRouter(_buildWebShell);
  VoidCallback? _unwatchBrowserMotion;
  bool _browserReduceMotion = false;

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
    if (kIsWeb) {
      webTheme.addListener(_refreshAppearance);
      webMotion.addListener(_refreshAppearance);
      _unwatchBrowserMotion = watchBrowserMotion((reduced) {
        if (mounted && _browserReduceMotion != reduced) {
          setState(() => _browserReduceMotion = reduced);
        }
      });
    }
  }

  @override
  void didUpdateWidget(FloodAiApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dependencies == widget.dependencies) return;
    oldWidget.dependencies.session.removeListener(_sessionChanged);
    _listenToSession();
  }

  void _refreshAppearance() => setState(() {});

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
    _unwatchBrowserMotion?.call();
    if (kIsWeb) {
      webTheme.removeListener(_refreshAppearance);
      webMotion.removeListener(_refreshAppearance);
      _webRouter.dispose();
    }
    super.dispose();
  }

  Widget _buildWebShell(AppWebRouter router) => AppShell(
    key: ValueKey((widget.dependencies, _shellRevision)),
    dependencies: widget.dependencies,
    webRouter: router,
  );

  @override
  Widget build(BuildContext context) => kIsWeb
      ? MaterialApp.router(
          title: 'FloodAI',
          builder: (context, child) {
            final media = MediaQuery.of(context);
            return MediaQuery(
              data: media.copyWith(
                disableAnimations:
                    media.disableAnimations ||
                    _browserReduceMotion ||
                    !webMotion.value,
              ),
              child: child!,
            );
          },
          debugShowCheckedModeBanner: false,
          theme: buildFluidWebTheme(),
          darkTheme: buildFluidWebTheme(dark: true),
          themeMode: webTheme.value,
          themeAnimationDuration: _browserReduceMotion || !webMotion.value
              ? Duration.zero
              : FluidLayout.pageMotion,
          locale: const Locale('vi'),
          supportedLocales: const [Locale('vi'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          routeInformationParser: const AppWebRouteParser(),
          routerDelegate: _webRouter,
        )
      : MaterialApp(
          title: 'FloodAI',
          debugShowCheckedModeBanner: false,
          theme: isFloodMobile ? buildModernMobileTheme() : buildTheme(),
          locale: const Locale('vi'),
          supportedLocales: const [Locale('vi')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: AppShell(
            key: ValueKey((widget.dependencies, _shellRevision)),
            dependencies: widget.dependencies,
          ),
        );
}
