import 'dart:async';
import '../../features/weather/view_models/weather_location_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/navigation/leave_guard.dart';
import '../../core/theme/app_theme.dart';
import '../app_dependencies.dart';
import '../../features/areas/models/area.dart';
import '../../features/areas/views/area_overview_view.dart';
import '../../shared/widgets/app_bottom_navigation.dart';
import '../../features/areas/views/followed_areas_view.dart';
import '../../features/areas/view_models/followed_areas_view_model.dart';
import '../../features/auth/view_models/auth_view_model.dart';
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
import '../../features/profile/view_models/profile_view_model.dart';
import '../../features/profile/views/profile_view.dart';
import '../../features/weather/view_models/weather_view_model.dart';
import '../../features/weather/views/weather_view.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.dependencies});
  final AppDependencies dependencies;
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  final _selectedTab = ValueNotifier(0);
  int get tab => _selectedTab.value;
  int _areaPostVersion = 0;
  LeaveGuard? _confirmLeave;
  bool _composing = false;
  late bool _platformReduceMotion = WidgetsBinding
      .instance
      .platformDispatcher
      .accessibilityFeatures
      .reduceMotion;
  final navigators = List.generate(5, (_) => GlobalKey<NavigatorState>());
  late final _tabNavigators = [
    for (var i = 0; i < navigators.length; i++)
      Navigator(
        key: navigators[i],
        onGenerateRoute: (_) =>
            MaterialPageRoute<void>(builder: (_) => root(i)),
      ),
  ];
  late final weather = WeatherViewModel(widget.dependencies.weather);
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(weatherLocation.restore());
    });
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
  late final hydrology = FlowCatalogViewModel(widget.dependencies.flow);
  late final flowFollows = FlowFollowsViewModel(
    widget.dependencies.flow,
    widget.dependencies.session,
  );
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _selectedTab.dispose();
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

  Future<void> selectTab(int next) async {
    if (next == tab) return;
    if (_confirmLeave != null && !await _confirmLeave!()) return;
    if (!mounted) return;
    _selectedTab.value = next;
    if (next == 3 && !hydrology.initialized) {
      unawaited(hydrology.initialize());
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
      _selectedTab.value = 4;
      return;
    }
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    _composing = true;
    final owner = session.user!.id, generation = session.generation;
    final selected = community.selectedArea;
    final composer = PostComposerViewModel(
      widget.dependencies.community,
      ownerIsCurrent: () =>
          session.user?.id == owner && session.generation == generation,
    );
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
    _composing = false;
  }

  void openAreaPost(Area area, int postId) {
    final version = ++_areaPostVersion;
    navigators[2].currentState!.popUntil((route) => route.isFirst);
    community.select(area.id, name: area.name, area: area);
    _selectedTab.value = 2;
    navigators[2].currentState!
        .push(
          MaterialPageRoute<void>(
            builder: (_) => PostDetailsView(
              postId: postId,
              repository: widget.dependencies.community,
              areas: widget.dependencies.areas,
              session: widget.dependencies.session,
              onSignIn: () => selectTab(4),
              registerLeaveGuard: (guard) => _confirmLeave = guard,
            ),
          ),
        )
        .then((_) {
          if (mounted && version == _areaPostVersion && tab == 2) {
            _selectedTab.value = 1;
          }
        });
  }

  void openArea(Area area) {
    navigators[1].currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => AreaOverviewView(
          area: area,
          weather: widget.dependencies.weather,
          community: widget.dependencies.community,
          followed: followed,
          onSignIn: () => _selectedTab.value = 4,
          onPost: (id) => openAreaPost(area, id),
          onWeather: (selected) {
            navigators[0].currentState?.popUntil((route) => route.isFirst);
            weatherLocation.selectManual(selected);
            _selectedTab.value = 0;
          },
          onCommunity: (selected) {
            ++_areaPostVersion;
            navigators[2].currentState?.popUntil((route) => route.isFirst);
            community.select(selected.id, name: selected.name, area: selected);
            _selectedTab.value = 2;
          },
        ),
      ),
    );
  }

  Widget root(int index) => switch (index) {
    0 => WeatherView(
      model: weather,
      areas: widget.dependencies.areas,
      location: weatherLocation,
    ),
    1 => FollowedAreasView(
      model: followed,
      repository: widget.dependencies.areas,
      onSignIn: () => _selectedTab.value = 4,
      onOpenArea: openArea,
    ),
    2 => CommunityView(
      model: community,
      areas: widget.dependencies.areas,
      repository: widget.dependencies.community,
      session: widget.dependencies.session,
      onSignIn: () => selectTab(4),
      onCompose: compose,
      onMine: openMine,
      registerLeaveGuard: (guard) => _confirmLeave = guard,
    ),
    3 => FlowCatalogView(
      model: hydrology,
      follows: flowFollows,
      areas: widget.dependencies.areas,
      onSignIn: () => selectTab(4),
    ),
    _ => ProfileView(
      model: profile,
      auth: auth,
      openConnection: () {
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
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: AppSystemUi.light,
    child: Scaffold(
      extendBody: true,
      body: ValueListenableBuilder<int>(
        valueListenable: _selectedTab,
        builder: (context, selected, _) => IndexedStack(
          index: selected,
          children: [
            for (var i = 0; i < navigators.length; i++)
              NavigatorPopHandler<Object?>(
                enabled: selected == i,
                onPopWithResult: (result) =>
                    navigators[i].currentState!.pop(result),
                child: TickerMode(
                  enabled: selected == i,
                  child: _tabNavigators[i],
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: ValueListenableBuilder<int>(
        valueListenable: _selectedTab,
        builder: (context, selected, _) => AppBottomNavigation(
          selectedIndex: selected,
          onSelected: selectTab,
          reduceMotion: _platformReduceMotion,
        ),
      ),
    ),
  );
}
