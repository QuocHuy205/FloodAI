import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../models/weather.dart';
import '../../presentation/mobile_weather_atmosphere.dart';
import '../../presentation/weather_media.dart';
import '../../presentation/weather_period.dart';
import '../../presentation/weather_motion.dart';
import '../../presentation/sky_weather_motion.dart';

class WeatherBackground extends StatefulWidget {
  const WeatherBackground({
    super.key,
    required this.scene,
    required this.child,
    this.assetOverride,
    this.period,
    this.animate = false,
    this.webHero = false,
    this.atmospheric = false,
    this.mobileSky = false,
    this.currentWeather,
    this.motionFactory,
  });
  final WeatherScene scene;
  final WeatherPeriod? period;
  final Widget child;
  final String? assetOverride;

  /// Only Main opts into motion. Summaries stay static.
  final bool animate;
  final bool webHero, atmospheric;
  final bool mobileSky;
  final CurrentWeather? currentWeather;
  @visibleForTesting
  final WeatherMotionFactory? motionFactory;
  @override
  State<WeatherBackground> createState() => _WeatherBackgroundState();
}

class _WeatherBackgroundState extends State<WeatherBackground>
    with WidgetsBindingObserver {
  final _surface = GlobalKey();
  WeatherMotion? _player;
  String? _loadedAsset;
  String? _requestedAsset;
  static Future<void>? _queue;
  static _WeatherBackgroundState? _owner;
  int _generation = 0;
  bool _disposed = false, _foreground = true, _visible = true;
  bool _wanted = false, _paintVideo = false, _reduced = false;
  bool _checkScheduled = false;
  ScrollPosition? _scroll;
  WeatherMedia get _media => widget.period == null
      ? WeatherMedia.forScene(widget.scene)
      : widget.webHero
      ? WeatherMedia.forWebSky(widget.scene, widget.period!)
      : widget.mobileSky
      ? WeatherMedia.forMobileSky(widget.scene, widget.period!)
      : WeatherMedia.forSky(widget.scene, widget.period!);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = _isVisibleLifecycle(lifecycle);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (_scroll != position) {
      _scroll?.removeListener(_checkVisibility);
      _scroll = position;
      _scroll?.addListener(_checkVisibility);
    }
    final media = MediaQuery.maybeOf(context);
    _reduced =
        (media?.disableAnimations ?? false) ||
        (!widget.webHero && (media?.accessibleNavigation ?? false)) ||
        ((widget.webHero || widget.mobileSky) &&
            View.of(
              context,
            ).platformDispatcher.accessibilityFeatures.reduceMotion);
    _update();
    _checkVisibility();
  }

  @override
  void didUpdateWidget(covariant WeatherBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scene != widget.scene ||
        oldWidget.period != widget.period ||
        oldWidget.animate != widget.animate ||
        oldWidget.webHero != widget.webHero ||
        oldWidget.atmospheric != widget.atmospheric ||
        oldWidget.mobileSky != widget.mobileSky ||
        oldWidget.assetOverride != widget.assetOverride ||
        oldWidget.motionFactory != widget.motionFactory) {
      _update();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = _isVisibleLifecycle(state);
    _update();
    if (widget.mobileSky && mounted) setState(() {});
  }

  bool _isVisibleLifecycle(AppLifecycleState? state) =>
      state == null ||
      state == AppLifecycleState.resumed ||
      (widget.webHero && state == AppLifecycleState.inactive);

  void _checkVisibility() {
    if (_disposed || _checkScheduled) return;
    _checkScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkScheduled = false;
      if (!mounted || _disposed) return;
      final box = _surface.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return;
      final rect = box.localToGlobal(Offset.zero) & box.size;
      final viewport = Offset.zero & MediaQuery.sizeOf(context);
      final next = rect.overlaps(viewport);
      if (_visible != next) {
        _visible = next;
        _update();
      }
    });
  }

  void _enqueue(Future<void> Function() work) {
    final next = (_queue ?? Future<void>.value())
        .then((_) => work())
        .catchError((Object _) {});
    _queue = next;
    unawaited(
      next.whenComplete(() {
        if (identical(_queue, next)) _queue = null;
      }),
    );
  }

  void _update() {
    if (_disposed) return;
    final supported =
        widget.motionFactory != null ||
        kIsWeb ||
        {
          TargetPlatform.android,
          TargetPlatform.iOS,
          TargetPlatform.macOS,
        }.contains(defaultTargetPlatform);
    final active =
        widget.animate &&
        !_reduced &&
        _foreground &&
        _visible &&
        TickerMode.of(context) &&
        (ModalRoute.of(context)?.isCurrent ?? true) &&
        (widget.assetOverride == null || widget.atmospheric);
    final asset = active && supported ? _media.video : null;
    if (_wanted == active && _requestedAsset == asset) return;
    _wanted = active;
    _requestedAsset = asset;
    final generation = ++_generation;
    // An obsolete surface is never painted beside the newly selected data.
    _paintVideo = false;
    _enqueue(() => _replace(generation));
  }

  Future<void> _release() async {
    if (_owner == this) _owner = null;
    final player = _player;
    _player = null;
    _loadedAsset = null;
    if (player == null) return;
    player.removeListener(_playerChanged);
    try {
      await player.pause();
    } catch (_) {
      /* Decoder already stopped. */
    }
    try {
      await player.close();
    } catch (_) {
      /* Static poster remains usable. */
    }
  }

  Future<void> _replace(int generation) async {
    if (generation != _generation || _disposed) return;
    await _release();
    if (generation != _generation || _disposed) return;
    final asset = _requestedAsset;
    if (!_wanted || asset == null) {
      if (mounted) setState(() => _paintVideo = false);
      return;
    }
    final previous = _owner;
    if (previous != null && previous != this) await previous._release();
    if (_disposed || generation != _generation) return;
    _owner = this;
    final player = (widget.motionFactory ?? AssetWeatherMotion.new)(asset);
    _player = player;
    try {
      await player.initialize().timeout(const Duration(seconds: 8));
      if (_disposed || generation != _generation || player.failed) {
        await _release();
        return;
      }
      _loadedAsset = asset;
      player.addListener(_playerChanged);
      await player.play();
      if (!_disposed && mounted && generation == _generation) {
        setState(() => _paintVideo = true);
      }
    } catch (_) {
      await _release();
      if (mounted && !_disposed && generation == _generation) {
        setState(() => _paintVideo = false);
      }
    }
  }

  void _playerChanged() {
    if (_disposed || !mounted || _player?.failed != true) return;
    _paintVideo = false;
    ++_generation;
    _enqueue(_release);
    setState(() {});
  }

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    WidgetsBinding.instance.removeObserver(this);
    _scroll?.removeListener(_checkVisibility);
    _enqueue(_release);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = _media;
    final asset = widget.assetOverride ?? media.poster;
    final player = _player;
    final show =
        _paintVideo &&
        _wanted &&
        !_reduced &&
        _foreground &&
        _loadedAsset == media.video &&
        player != null &&
        player.ready &&
        !player.failed;
    final staticOnly = _reduced || (!widget.animate && !widget.atmospheric);
    return Stack(
      key: _surface,
      children: [
        const Positioned.fill(
          child: ColoredBox(color: AppColors.weatherBackdrop),
        ),
        Positioned.fill(
          child: ExcludeSemantics(
            child: SkyWeatherMotion(
              scene: widget.scene,
              active:
                  !widget.mobileSky &&
                  !widget.atmospheric &&
                  _wanted &&
                  widget.period != null &&
                  !show,
              child: AnimatedSwitcher(
                duration: staticOnly
                    ? Duration.zero
                    : Duration(
                        milliseconds: widget.atmospheric
                            ? 260
                            : widget.webHero || widget.mobileSky
                            ? 620
                            : 400,
                      ),
                child: Image.asset(
                  asset,
                  key: ValueKey(asset),
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  gaplessPlayback: false,
                  errorBuilder: (_, error, stack) => ColoredBox(
                    color: media.isNight
                        ? const Color(0xFF101F2E)
                        : const Color(0xFF3D5969),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (show)
          Positioned.fill(
            child: ExcludeSemantics(
              child: IgnorePointer(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(_loadedAsset),
                  tween: Tween(begin: 0, end: 1),
                  builder: (_, opacity, child) =>
                      Opacity(opacity: opacity, child: child),
                  duration: const Duration(milliseconds: 350),
                  child: ClipRect(
                    child: RepaintBoundary(
                      child: FittedBox(
                        fit: BoxFit.cover,
                        child: SizedBox(
                          width: player.size.width,
                          height: player.size.height,
                          child: player.view(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (!widget.atmospheric)
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: widget.webHero
                    ? const LinearGradient(
                        colors: [
                          Color(0xDC071622),
                          Color(0x8210202C),
                          Color(0x460B1C28),
                        ],
                        stops: [0, .55, 1],
                      )
                    : LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(
                            alpha: media.isNight ? .20 : .38,
                          ),
                          Colors.black.withValues(
                            alpha: media.isNight ? .24 : .36,
                          ),
                          AppColors.weatherBackdrop.withValues(alpha: .62),
                        ],
                        stops: const [0, .55, 1],
                      ),
              ),
            ),
          ),
        if (widget.webHero && !widget.atmospheric)
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x2406111A),
                    Colors.transparent,
                    Color(0xA906111A),
                  ],
                  stops: [0, .43, 1],
                ),
              ),
            ),
          ),
        // Paint rain over the sky tint and behind the forecast content.
        if (widget.mobileSky &&
            _wanted &&
            widget.period != null &&
            MobileWeatherAtmosphere.supports(widget.scene))
          Positioned.fill(
            key: const ValueKey('mobile-weather-atmosphere'),
            child: ClipRect(
              child: MobileWeatherAtmosphere(
                scene: widget.scene,
                weather: widget.currentWeather,
              ),
            ),
          ),
        DefaultTextStyle.merge(
          style: const TextStyle(color: Colors.white),
          child: IconTheme.merge(
            data: const IconThemeData(color: Colors.white),
            child: widget.child,
          ),
        ),
      ],
    );
  }
}
