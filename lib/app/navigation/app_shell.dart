import 'dart:async';
import '../../features/weather/view_models/weather_location_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/location/device_location.dart';
import '../../core/network/api_exception.dart';
import '../../core/navigation/leave_guard.dart';
import '../../core/theme/app_theme.dart';
import '../app_dependencies.dart';
import '../../features/areas/models/area.dart';
import '../../features/areas/views/area_overview_view.dart';
import '../../shared/widgets/app_bottom_navigation.dart';
import '../../shared/widgets/web_page_scroll.dart';
import '../../shared/widgets/mobile_sheet.dart';
import '../../features/areas/views/followed_areas_view.dart';
import '../../features/areas/view_models/followed_areas_view_model.dart';
import '../../features/auth/view_models/auth_view_model.dart';
import '../../features/auth/views/auth_view.dart';
import '../../features/community/view_models/community_view_model.dart';
import '../../features/community/views/community_view.dart';
import '../../features/community/views/post_details_view.dart';
import '../../features/community/views/post_composer_view.dart';
import '../../features/community/views/my_posts_view.dart';
import '../../features/community/view_models/post_composer_view_model.dart';
import '../../features/connection/view_models/connection_view_model.dart';
import '../../features/connection/views/connection_view.dart';
import '../../features/flow/view_models/flow_view_models.dart';
import '../../features/flow/views/flow_catalog_view.dart';
import '../../features/home_widget/weather_widget_bridge.dart';
import '../../features/profile/view_models/profile_view_model.dart';
import '../../features/profile/views/profile_view.dart';
import '../../features/weather/view_models/weather_view_model.dart';
import '../../features/weather/models/weather.dart';
import '../../features/weather/views/weather_view.dart';

import '../../core/theme/mobile_theme.dart';
import 'app_web_router.dart';
import 'floating_web_navigation.dart';
import '../../features/weather/views/widgets/atmospheric_scene.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.dependencies, this.webRouter});
  final AppDependencies dependencies;
  final AppWebRouter? webRouter;
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  final _selectedTab = ValueNotifier(0);
  final _topIsRoot = List.generate(5, (_) => ValueNotifier(true));
  final _savedForecastsOnly = ValueNotifier(false);
  final _navigationRaised = ValueNotifier(false);
  final _webTabRaised = List.filled(5, false);
  int get tab => _selectedTab.value;
  int _areaPostVersion = 0;
  LeaveGuard? _confirmLeave;
  bool _composing = false;
  bool _authenticationOpen = false;
  late bool _platformReduceMotion = WidgetsBinding
      .instance
      .platformDispatcher
      .accessibilityFeatures
      .reduceMotion;
  final navigators = List.generate(5, (_) => GlobalKey<NavigatorState>());
  late final _tabNavigators = [
    for (var i = 0; i < navigators.length; i++) _buildTabNavigator(i),
  ];

  Widget _buildTabNavigator(int i) {
    final web = widget.webRouter != null;
    final navigator = Navigator(
      key: navigators[i],
      observers: isFloodMobile
          ? [
              _TabTopObserver((first) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _topIsRoot[i].value = first;
                });
              }),
            ]
          : const [],
      onGenerateRoute: (_) => MaterialPageRoute<void>(
        builder: (_) => web ? WebPageScroll(child: root(i)) : root(i),
      ),
    );
    // IndexedStack keeps every route mounted. A shell-wide AnimatedTheme
    // would rebuild even the hidden routes on every frame of a tab switch.
    if (!web) return navigator;
    if (i == 0) {
      return ListenableBuilder(
        listenable: weather,
        child: navigator,
        builder: (context, child) =>
            Theme(data: sceneTheme(context, weather.current, i), child: child!),
      );
    }
    if (i == 3) {
      return Builder(
        builder: (context) =>
            Theme(data: sceneTheme(context, null, i), child: navigator),
      );
    }
    return navigator;
  }

  late final weather = WeatherViewModel(widget.dependencies.weather);
  final _weatherWidget = WeatherWidgetBridge();
  CurrentWeather? _lastWidgetWeather;
  WeatherForecast? _lastWidgetForecast;
  bool _listeningForWidget = false;
  late final weatherLocation = WeatherLocationViewModel(
    weather,
    widget.dependencies.areas,
    widget.dependencies.deviceLocation,
    widget.dependencies.locationStore,
  );
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.webRouter case final router?) {
      _setTab(router.currentConfiguration.tab, report: false);
      router.restoreLocation = _restoreWebLocation;
      if (router.currentConfiguration.register case final register?) {
        _scheduleWebAuth(register);
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (_weatherWidget.supported) {
        _listeningForWidget = true;
        _weatherWidget.listen(() async {
          await _openWeatherWidget();
        });
        weather.addListener(_publishWeatherWidget);
        if (await _openWeatherWidget() || !mounted) return;
      }
      unawaited(weatherLocation.restore());
    });
  }

  Future<bool> _openWeatherWidget() async {
    final launch = await _weatherWidget.takeLaunch();
    if (!mounted || launch == null) return false;
    if (launch.river case final point?) {
      await openTabRoot(3);
      if (mounted && tab == 3) hydrology.requestWidgetPoint(point);
      // The weather tab can still restore its own saved location.
      return false;
    }
    await openTabRoot(0);
    if (!mounted || tab != 0) return false;
    final area = launch.area;
    if (area != null) unawaited(weatherLocation.selectTemporary(area));
    return area != null;
  }

  void _publishWeatherWidget() {
    final forecast = weather.forecast;
    if (forecast != null && !identical(forecast, _lastWidgetForecast)) {
      _lastWidgetForecast = forecast;
      unawaited(
        _weatherWidget.publishForecast(
          widget.dependencies.api.config.baseUri,
          forecast,
        ),
      );
    }
    final current = weather.current;
    if (current == null || identical(current, _lastWidgetWeather)) return;
    _lastWidgetWeather = current;
    unawaited(
      _weatherWidget.publish(widget.dependencies.api.config.baseUri, current),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && tab == 0) {
      unawaited(weatherLocation.resumed());
    }
  }

  @override
  void didChangeAccessibilityFeatures() {
    final reduceMotion = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .reduceMotion;
    if (_platformReduceMotion != reduceMotion) {
      setState(() => _platformReduceMotion = reduceMotion);
    }
  }

  late final auth = AuthViewModel(
    widget.dependencies.auth,
    widget.dependencies.session,
  );
  late final followed = FollowedAreasViewModel(
    widget.dependencies.areas,
    widget.dependencies.weather,
    widget.dependencies.session,
  );
  late final profile = ProfileViewModel(widget.dependencies.session);
  late final community = CommunityViewModel(widget.dependencies.community);
  late final hydrology = FlowCatalogViewModel(
    widget.dependencies.flow,
    onForecast: _weatherWidget.supported
        ? (data) => unawaited(
            _weatherWidget.publishRiver(
              widget.dependencies.api.config.baseUri,
              data,
            ),
          )
        : null,
  );
  late final flowFollows = FlowFollowsViewModel(
    widget.dependencies.flow,
    widget.dependencies.session,
  );
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_listeningForWidget) {
      _weatherWidget.dispose();
      weather.removeListener(_publishWeatherWidget);
    }
    if (widget.webRouter?.restoreLocation == _restoreWebLocation) {
      widget.webRouter!.restoreLocation = null;
    }
    widget.dependencies.session.removeListener(_openRequestedWebAuth);
    _selectedTab.dispose();
    for (final routeVisibility in _topIsRoot) {
      routeVisibility.dispose();
    }
    _savedForecastsOnly.dispose();
    _navigationRaised.dispose();
    weatherLocation.dispose();
    weather.dispose();
    followed.dispose();
    auth.dispose();
    profile.dispose();
    community.dispose();
    hydrology.dispose();
    flowFollows.dispose();
    super.dispose();
  }

  void _setTab(int next, {bool report = true}) {
    _selectedTab.value = next;
    if (widget.webRouter != null) _navigationRaised.value = _webTabRaised[next];
    if (report) widget.webRouter?.showTab(next);
    if (next == 3 && !hydrology.initialized) {
      unawaited(hydrology.initialize());
    }
  }

  Future<bool> _restoreWebTab(int next) async {
    if (next == tab) return true;
    if (_confirmLeave != null && !await _confirmLeave!()) return false;
    if (!mounted) return false;
    _setTab(next, report: false);
    return true;
  }

  Future<bool> _restoreWebLocation(AppWebLocation location) async {
    final router = widget.webRouter!;
    if (router.activeAuth != null && auth.busy) return false;
    if (!await _restoreWebTab(location.tab) || !mounted) return false;
    if (router.activeAuth != location.register) {
      router.dismissAuth(untilMode: location.register);
      if (router.activeAuth != location.register && location.register != null) {
        _scheduleWebAuth(location.register!);
      }
    }
    return true;
  }

  bool? _requestedWebAuth;

  void _scheduleWebAuth(bool register) {
    _requestedWebAuth = register;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _openRequestedWebAuth();
    });
  }

  void _openRequestedWebAuth() {
    final session = widget.dependencies.session;
    session.removeListener(_openRequestedWebAuth);
    if (_requestedWebAuth case final register?) {
      if (session.restoring) {
        session.addListener(_openRequestedWebAuth);
        return;
      }
      _requestedWebAuth = null;
      if (widget.webRouter!.currentConfiguration.register != register) return;
      if (session.user != null) {
        widget.webRouter!.clearRequestedAuth();
      } else {
        unawaited(openAuthentication(register: register));
      }
    }
  }

  Future<void> selectTab(int next) async {
    if (next == tab || !await _restoreWebTab(next) || !mounted) return;
    widget.webRouter?.showTab(tab);
  }

  Future<void> openAuthentication({bool register = false}) async {
    final session = widget.dependencies.session;
    if (_authenticationOpen || session.restoring || session.user != null) {
      return;
    }
    _authenticationOpen = true;
    auth.clearFeedback();
    try {
      await Navigator.of(context, rootNavigator: true).push<String>(
        AuthView.route(
          auth,
          register: register,
          reduceMotion:
              _platformReduceMotion || MediaQuery.disableAnimationsOf(context),
        ),
      );
    } finally {
      _authenticationOpen = false;
    }
  }

  Future<void> openTabRoot(int index) async {
    await selectTab(index);
    if (mounted && tab == index) {
      navigators[index].currentState?.popUntil((route) => route.isFirst);
    }
  }

  void openMine() {
    navigators[2].currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => MyPostsView(repository: widget.dependencies.community),
      ),
    );
  }

  Future<void> compose() async {
    if (_composing) return;
    final session = widget.dependencies.session;
    if (session.user == null) {
      await openAuthentication();
      return;
    }
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() => _composing = true);
    final owner = session.user!.id, generation = session.generation;
    final selected = community.selectedArea;
    final composer = PostComposerViewModel(
      widget.dependencies.community,
      ownerIsCurrent: () =>
          session.user?.id == owner && session.generation == generation,
    );
    try {
      await navigators[2].currentState!.push(
        MaterialPageRoute<bool>(
          builder: (_) => PostComposerView(
            model: composer,
            areas: widget.dependencies.areas,
            gallery: widget.dependencies.gallery,
            initialArea: selected,
            registerLeaveGuard: (guard) => _confirmLeave = guard,
            onMine: openMine,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _composing = false);
    }
  }

  void openAreaPost(Area area, int postId) {
    final version = ++_areaPostVersion;
    navigators[2].currentState!.popUntil((route) => route.isFirst);
    community.select(area.id, name: area.name, area: area);
    _setTab(2);
    navigators[2].currentState!
        .push(
          MaterialPageRoute<void>(
            builder: (_) => PostDetailsView(
              postId: postId,
              repository: widget.dependencies.community,
              areas: widget.dependencies.areas,
              session: widget.dependencies.session,
              onSignIn: openAuthentication,
              registerLeaveGuard: (guard) => _confirmLeave = guard,
            ),
          ),
        )
        .then((_) {
          if (mounted && version == _areaPostVersion && tab == 2) {
            _setTab(1);
          }
        });
  }

  void openArea(Area area) {
    navigators[1].currentState!.push(
      MaterialPageRoute<void>(builder: (_) => _areaOverview(area)),
    );
  }

  void openAreaWeather(Area area) {
    navigators[0].currentState?.popUntil((route) => route.isFirst);
    weatherLocation.selectManual(area);
    _setTab(0);
  }

  Widget _areaOverview(Area area, {bool embedded = false}) => AreaOverviewView(
    area: area,
    embedded: embedded,
    weather: widget.dependencies.weather,
    community: widget.dependencies.community,
    followed: followed,
    onSignIn: openAuthentication,
    onPost: (id) => openAreaPost(area, id),
    onCompose: isFloodMobile
        ? () async {
            await selectTab(2);
            if (!mounted || tab != 2 || _composing) return;
            ++_areaPostVersion;
            navigators[2].currentState?.popUntil((route) => route.isFirst);
            unawaited(community.select(area.id, name: area.name, area: area));
            await compose();
          }
        : null,
    onWeather: openAreaWeather,
    onCommunity: (selected) {
      ++_areaPostVersion;
      navigators[2].currentState?.popUntil((route) => route.isFirst);
      community.select(selected.id, name: selected.name, area: selected);
      _setTab(2);
    },
  );

  Future<Area?> _locateArea() async {
    final dependencies = widget.dependencies;
    String message;
    try {
      final position = await dependencies.deviceLocation.current(
        requestPermission: true,
      );
      final result = await dependencies.areas.resolveLocation(position);
      if (result.status == 'MATCHED' && result.area != null) return result.area;
      message =
          'Chưa xác định được địa phương. Bạn có thể tìm theo tên khu vực.';
    } on LocationFailure catch (error) {
      message = error.message;
    } on ApiException catch (error) {
      message = error.message;
    } on FormatException {
      message = 'Phản hồi vị trí chưa hợp lệ. Bạn có thể tìm theo tên khu vực.';
    }
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
    return null;
  }

  Widget _weatherRoot() {
    final view = WeatherView(
      model: weather,
      areas: widget.dependencies.areas,
      location: weatherLocation,
      onRivers: () => selectTab(3),
    );
    return isFloodMobile ? Theme(data: buildMobileTheme(), child: view) : view;
  }

  Widget root(int index) => switch (index) {
    0 => _weatherRoot(),
    1 => FollowedAreasView(
      model: followed,
      repository: widget.dependencies.areas,
      weatherRepository: widget.dependencies.weather,
      onSignIn: openAuthentication,
      onOpenArea: openArea,
      onOpenWeather: openAreaWeather,
      initialArea: () => weather.area,
      onLocate: _locateArea,
    ),
    2 => CommunityView(
      weatherRepository: widget.dependencies.weather,
      weather: weather,
      model: community,
      areas: widget.dependencies.areas,
      repository: widget.dependencies.community,
      session: widget.dependencies.session,
      onSignIn: openAuthentication,
      onCompose: compose,
      onMine: openMine,
      registerLeaveGuard: (guard) => _confirmLeave = guard,
    ),
    3 => FlowCatalogView(
      model: hydrology,
      follows: flowFollows,
      areas: widget.dependencies.areas,
      onSignIn: openAuthentication,
      savedOnly: _savedForecastsOnly,
    ),
    _ => ProfileView(
      model: profile,
      areas: followed,
      flows: flowFollows,
      onSignIn: openAuthentication,
      onRegister: () => openAuthentication(register: true),
      openFollowedAreas: () => openTabRoot(1),
      openSavedForecasts: () async {
        await openTabRoot(3);
        if (mounted && tab == 3) _savedForecastsOnly.value = true;
      },
      openMyPosts: () {
        navigators[4].currentState!.push(
          MaterialPageRoute<void>(
            builder: (_) =>
                MyPostsView(repository: widget.dependencies.community),
          ),
        );
      },
      openLocationSettings:
          widget.dependencies.deviceLocation.openPermissionSettings,
      openConnection: () {
        if (isFloodMobile) {
          showMobileSheet<void>(
            context,
            builder: (_) => ConnectionView(
              model: ConnectionViewModel(widget.dependencies.api),
              inSheet: true,
            ),
          );
          return;
        }
        navigators[4].currentState!.push(
          MaterialPageRoute<void>(
            builder: (_) => ConnectionView(
              model: ConnectionViewModel(widget.dependencies.api),
            ),
          ),
        );
      },
    ),
  };
  @override
  Widget build(BuildContext context) {
    final web = widget.webRouter != null;
    final showTop = web;
    final shellVisible =
        (!isFloodMobile && !web) || (ModalRoute.isCurrentOf(context) ?? true);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.light,
      child: Scaffold(
        extendBody: !showTop,
        body: ValueListenableBuilder<int>(
          valueListenable: _selectedTab,
          builder: (context, selected, _) {
            final pages = IndexedStack(
              index: selected,
              children: [
                for (var i = 0; i < navigators.length; i++)
                  NavigatorPopHandler<Object?>(
                    enabled: selected == i,
                    onPopWithResult: (result) {
                      if (tab == i) {
                        unawaited(navigators[i].currentState!.maybePop(result));
                      }
                    },
                    child: TickerMode(
                      enabled: selected == i && shellVisible,
                      child: _tabNavigators[i],
                    ),
                  ),
              ],
            );
            if (!web) {
              if (isFloodMobile) {
                return FluidPageTransition(
                  index: selected,
                  duration: MobileMotion.tab,
                  reducedMotion:
                      _platformReduceMotion || MobileMotion.reduced(context),
                  child: pages,
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [Expanded(child: pages)],
              );
            }
            return Stack(
              fit: StackFit.expand,
              children: [
                ListenableBuilder(
                  listenable: weather,
                  builder: (_, _) => AtmosphericScene(
                    current: weather.current,
                    tab: selected,
                    visible: shellVisible,
                  ),
                ),
                SafeArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ListenableBuilder(
                        listenable: Listenable.merge([
                          _navigationRaised,
                          widget.dependencies.session,
                          if (selected == 0) weather,
                        ]),
                        builder: (context, _) => Theme(
                          data: sceneTheme(context, weather.current, selected),
                          child: FloatingWebNavigation(
                            selectedIndex: selected,
                            onSelected: selectTab,
                            raised: _navigationRaised.value,
                            onLogin: openAuthentication,
                            accountName:
                                widget.dependencies.session.user?.displayName,
                          ),
                        ),
                      ),
                      Expanded(
                        key: const ValueKey('section-navigators'),
                        child: FluidPageTransition(
                          index: selected,
                          duration: const Duration(milliseconds: 170),
                          reducedMotion:
                              _platformReduceMotion ||
                              MediaQuery.disableAnimationsOf(context),
                          child: NotificationListener<ScrollNotification>(
                            onNotification: (notification) {
                              if (notification.depth == 0 &&
                                  notification.metrics.axis == Axis.vertical &&
                                  selected == tab) {
                                final raised =
                                    notification.metrics.extentBefore > 14;
                                _webTabRaised[selected] = raised;
                                _navigationRaised.value = raised;
                              }
                              return false;
                            },
                            child: pages,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        bottomNavigationBar: showTop
            ? null
            : ValueListenableBuilder<int>(
                valueListenable: _selectedTab,
                builder: (context, selected, _) {
                  final navigation = AppBottomNavigation(
                    selectedIndex: selected,
                    onSelected: selectTab,
                    reduceMotion: _platformReduceMotion,
                  );
                  if (!isFloodMobile) return navigation;
                  return ValueListenableBuilder<bool>(
                    valueListenable: _topIsRoot[selected],
                    child: navigation,
                    builder: (_, first, child) =>
                        first && !_composing ? child! : const SizedBox.shrink(),
                  );
                },
              ),
      ),
    );
  }
}

class _TabTopObserver extends NavigatorObserver {
  _TabTopObserver(this.onChanged);
  final ValueChanged<bool> onChanged;

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    onChanged(topRoute.isFirst);
  }
}
