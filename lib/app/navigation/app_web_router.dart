import 'package:flutter/material.dart';

typedef AppWebLocation = ({int tab, bool? register});

/// The browser address identifies a section. Each section keeps its existing
/// Navigator for pickers, details and other in-app routes.
class AppWebRouteParser extends RouteInformationParser<AppWebLocation> {
  const AppWebRouteParser();

  static const paths = [
    'thoi-tiet',
    'khu-vuc',
    'cong-dong',
    'song-ngoi',
    'ca-nhan',
  ];

  @override
  Future<AppWebLocation> parseRouteInformation(
    RouteInformation routeInformation,
  ) async {
    final segments = routeInformation.uri.pathSegments;
    final tab = segments.isEmpty ? -1 : paths.indexOf(segments.first);
    final register = switch (segments) {
      [_, 'dang-nhap'] when tab >= 0 => false,
      [_, 'dang-ky'] when tab >= 0 => true,
      _ => null,
    };
    return (tab: tab < 0 ? 0 : tab, register: register);
  }

  @override
  RouteInformation restoreRouteInformation(AppWebLocation configuration) =>
      RouteInformation(
        uri: Uri(
          pathSegments: [
            '',
            paths[configuration.tab],
            if (configuration.register case final register?)
              register ? 'dang-ky' : 'dang-nhap',
          ],
        ),
      );
}

class AppWebRouter extends RouterDelegate<AppWebLocation> with ChangeNotifier {
  AppWebRouter(this.buildShell);

  final Widget Function(AppWebRouter router) buildShell;
  final _navigator = GlobalKey<NavigatorState>();
  late final _observer = _WebAuthObserver(_authChanged);
  Future<bool> Function(AppWebLocation location)? restoreLocation;
  AppWebLocation _location = (tab: 0, register: null);
  BuildContext? _context;
  bool _applying = false;

  @override
  AppWebLocation get currentConfiguration => _location;
  bool? get activeAuth => _observer.register;

  void showTab(int tab) {
    if (tab == _location.tab) return;
    _location = (tab: tab, register: _location.register);
    notifyListeners();
  }

  Future<void> leaveAuthForTab(int tab) async {
    final target = (tab: tab, register: null);
    await setNewRoutePath(target);
    if (_location == target) notifyListeners();
  }

  void _authChanged(bool? register) {
    if (_applying || _location.register == register) return;
    _location = (tab: _location.tab, register: register);
    final context = _context;
    if (register == null && context != null && context.mounted) {
      Router.neglect(context, notifyListeners);
    } else {
      notifyListeners();
    }
  }

  void dismissAuth({bool? untilMode}) {
    _navigator.currentState?.popUntil((route) {
      final mode = _WebAuthObserver.mode(route);
      return mode == null || mode == untilMode;
    });
  }

  void clearRequestedAuth() => _authChanged(null);

  @override
  Future<void> setNewRoutePath(AppWebLocation configuration) async {
    _applying = true;
    try {
      final restore = restoreLocation;
      if (restore == null || await restore(configuration)) {
        _location = configuration;
      }
    } finally {
      _applying = false;
    }
  }

  @override
  Future<bool> popRoute() async =>
      await _navigator.currentState?.maybePop() ?? false;

  @override
  Widget build(BuildContext context) {
    _context = context;
    return Navigator(
      key: _navigator,
      observers: [_observer],
      pages: [MaterialPage<void>(child: buildShell(this))],
      onDidRemovePage: (_) {},
    );
  }
}

class _WebAuthObserver extends NavigatorObserver {
  _WebAuthObserver(this.onChange);

  final ValueChanged<bool?> onChange;
  bool? register;

  static bool? mode(Route<dynamic> route) => switch (route.settings.name) {
    '/auth/login' => false,
    '/auth/register' => true,
    _ => null,
  };

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    if (topRoute is PopupRoute) return;
    final next = mode(topRoute);
    if (register == next) return;
    register = next;
    onChange(next);
  }
}
