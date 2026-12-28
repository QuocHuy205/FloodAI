import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/fluid_web_theme.dart';
import '../../models/weather.dart';
import '../../presentation/weather_media.dart';
import '../../presentation/weather_period.dart';
import '../../presentation/sky_weather_motion.dart';
import 'weather_background.dart';

typedef WebSky = ({WeatherScene scene, WeatherPeriod period, String poster});

WebSky resolveWebSky(CurrentWeather? weather) {
  if (weather == null) {
    return (
      scene: WeatherScene.neutral,
      period: WeatherPeriod.unknown,
      poster: 'assets/weather/cloudy.jpg',
    );
  }
  final scene = weatherScene(
    weather.code,
    weather.isDay,
    validAt: weather.validAt,
    timeZone: weather.timeZone,
  );
  final period = weatherPeriod(
    validAt: weather.validAt,
    timeZone: weather.timeZone,
    isDay: weather.isDay,
  );
  final image = WeatherMedia.forSky(scene, period);
  final poster = switch (scene) {
    WeatherScene.storm ||
    WeatherScene.heavyRain => 'assets/weather/posters/storm_day.jpg',
    WeatherScene.rainy || WeatherScene.drizzle => 'assets/weather/cloudy.jpg',
    WeatherScene.fog => 'assets/weather/posters/fog_day.jpg',
    WeatherScene.partlyCloudyNight || WeatherScene.cloudyNight =>
      'assets/weather/posters/mobile_cloudy_night.jpg',
    _ => image.poster,
  };
  return (scene: scene, period: period, poster: poster);
}

// Tint chart ink, glass and navigation together, retaining theme contrast.
ThemeData sceneTheme(BuildContext context, CurrentWeather? current, int tab) {
  final theme = Theme.of(context);
  if (tab != 0 && tab != 3) return theme;
  final dark = context.night;
  final (ink, panel) = tab == 3
      ? (
          dark ? const Color(0xff89ebd9) : const Color(0xff006158),
          const Color(0xff0b6465),
        )
      : switch (resolveWebSky(current).scene) {
          WeatherScene.sunny || WeatherScene.partlyCloudy => (
            dark ? const Color(0xffffdf9e) : const Color(0xff165e8c),
            const Color(0xff398ac4),
          ),
          WeatherScene.storm || WeatherScene.stormNight => (
            dark ? const Color(0xffcfccff) : const Color(0xff4d4b91),
            const Color(0xff644b91),
          ),
          WeatherScene.night ||
          WeatherScene.partlyCloudyNight ||
          WeatherScene.cloudyNight ||
          WeatherScene.overcastNight => (
            dark ? const Color(0xffb8d7ff) : const Color(0xff294f91),
            const Color(0xff354e91),
          ),
          WeatherScene.fog ||
          WeatherScene.fogNight ||
          WeatherScene.overcast ||
          WeatherScene.cloudy => (
            dark ? const Color(0xffc0e4ef) : const Color(0xff285e70),
            const Color(0xff547a88),
          ),
          _ => (context.sky.primary, context.sky.surface),
        };
  final scheme = context.sky;
  if (ink == scheme.primary && panel == scheme.surface) return theme;
  return theme.copyWith(
    colorScheme: scheme.copyWith(
      primary: ink,
      onPrimaryContainer: ink,
      primaryContainer: Color.lerp(
        scheme.primaryContainer,
        panel,
        dark ? .28 : .085,
      ),
      surface: Color.lerp(scheme.surface, panel, dark ? .22 : .035),
    ),
  );
}

class AtmosphericScene extends StatefulWidget {
  const AtmosphericScene({
    super.key,
    this.current,
    required this.tab,
    this.visible = true,
  });
  final CurrentWeather? current;
  final int tab;
  final bool visible;
  @override
  State<AtmosphericScene> createState() => _AtmosphericSceneState();
}

class _AtmosphericSceneState extends State<AtmosphericScene>
    with WidgetsBindingObserver {
  // The slow atmospheric drift doesn't need a new full-screen paint at every
  // display refresh. Wall time keeps rain speed independent of frame rate.
  final _elapsed = Stopwatch();
  final _clock = ValueNotifier<double>(0);
  Timer? _timer;
  bool get _active => _timer != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(AtmosphericScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (mounted) setState(_sync);
  }

  void _sync() {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    final active =
        widget.current != null &&
        widget.visible &&
        widget.tab == 0 &&
        TickerMode.of(context) &&
        lifecycle != AppLifecycleState.hidden &&
        lifecycle != AppLifecycleState.paused &&
        !FluidLayout.reducedMotion(context);
    if (active == _active) return;
    if (active) {
      _elapsed.start();
      _timer = Timer.periodic(const Duration(milliseconds: 40), (_) {
        _clock.value = (_elapsed.elapsedMilliseconds % 48000) / 48000;
      });
    } else {
      _elapsed.stop();
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sky = resolveWebSky(widget.current);
    final weather = widget.tab < 2;
    final hydro = widget.tab == 3;
    final dark = context.night;
    final storm =
        sky.scene == WeatherScene.storm || sky.scene == WeatherScene.stormNight;
    final base = dark
        ? (hydro
              ? const Color(0xff042830)
              : weather && storm
              ? const Color(0xff13172f)
              : const Color(0xff081e2e))
        : (hydro ? const Color(0xffe0f9f6) : const Color(0xffe1f3fa));
    final colors = weather
        ? (dark ? [.56, .23, .44, .93] : [.65, .45, .64, .95])
        : (dark ? [.69, .84, .9, .98] : [.76, .86, .9, .98]);
    final image = weather ? sky.poster : 'assets/auth/lake-hero.webp';
    final animate = _active && widget.current != null;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: base),
              RepaintBoundary(
                child: WeatherBackground(
                  webHero: true,
                  atmospheric: true,
                  scene: weather ? sky.scene : WeatherScene.neutral,
                  period: weather ? sky.period : WeatherPeriod.unknown,
                  assetOverride: image,
                  animate: animate && MediaQuery.sizeOf(context).width >= 500,
                  child: const SizedBox.expand(),
                ),
              ),
              if (animate)
                CustomPaint(
                  painter: _Air(
                    _clock,
                    sky.scene,
                    widget.current?.windDirection,
                    widget.current?.windSpeed,
                  ),
                ),
              AnimatedContainer(
                duration: FluidLayout.reducedMotion(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 260),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [for (final a in colors) base.withValues(alpha: a)],
                    stops: const [0, .29, .58, 1],
                  ),
                ),
              ),
              if (weather)
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        base.withValues(alpha: dark ? .51 : .62),
                        base.withValues(alpha: 0),
                        base.withValues(alpha: .18),
                      ],
                      stops: const [0, .7, 1],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Air extends CustomPainter {
  _Air(this.clock, this.scene, this.direction, this.speed)
    : super(repaint: clock);
  final ValueNotifier<double> clock;
  final WeatherScene scene;
  final double? direction, speed;
  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height, t = clock.value, a = 2 * math.pi * t;
    final fog = scene == WeatherScene.fog || scene == WeatherScene.fogNight;
    final sunny =
        scene == WeatherScene.sunny || scene == WeatherScene.partlyCloudy;
    final storm =
        scene == WeatherScene.storm || scene == WeatherScene.stormNight;
    void veil(
      double x,
      double y,
      double rx,
      double ry,
      Color color,
      double opacity,
    ) {
      final box = Rect.fromCenter(
        center: Offset(w * x, h * y),
        width: rx * w,
        height: ry * h,
      );
      c.save();
      c.translate(box.left, box.top);
      c.scale(box.width, box.height);
      const rect = Rect.fromLTWH(0, 0, 1, 1);
      c.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              color.withValues(alpha: 0),
            ],
          ).createShader(rect),
      );
      c.restore();
    }

    if (sunny) {
      veil(
        .77 + .04 * math.sin(a),
        .18,
        .83,
        .87,
        const Color(0xffffe2a5),
        .24 + .06 * math.sin(2 * a),
      );
    }
    if (storm) {
      veil(
        .65,
        .32,
        .94,
        .8,
        const Color(0xffcacdfa),
        .04 + .16 * math.pow(math.max(0, math.cos(4 * a)), 22),
      );
    }
    for (int i = 0; i < 3; i++) {
      veil(
        .5 + .37 * math.sin((1 + i) * a + i * 2),
        .32 + i * .16 + .05 * math.cos(a),
        1.15,
        .37,
        const Color(0xffd8e9fa),
        fog
            ? .38
            : i == 0
            ? .12
            : .085,
      );
    }
    final count = SkyMotionProfile.forScene(scene).rain;
    if (count == 0) return;
    final lean = direction == null
        ? -.12
        : -math.sin(direction! * math.pi / 180) *
              (speed ?? 10).clamp(0, 45) /
              90;
    final paint = Paint()..strokeCap = StrokeCap.round;
    for (
      var i = 0;
      i < math.min(count * (w < 600 ? 1 : 3), w < 600 ? 82 : 360);
      i++
    ) {
      final z = (i * 0.61803399) % 1;
      final y = ((t * (21 + (z * 44).floor()) + i * .41421) % 1) * (h + 50);
      final x = (w * (i * .75488) + y * lean) % (w + 48) - 24;
      final length = 6 + z * z * 32;
      paint
        ..strokeWidth = .5 + z * .95
        ..color = Colors.white.withValues(alpha: .10 + .32 * z);
      c.drawLine(Offset(x, y), Offset(x - lean * length, y - length), paint);
    }
  }

  @override
  bool shouldRepaint(_Air old) =>
      scene != old.scene ||
      direction != old.direction ||
      speed != old.speed ||
      clock != old.clock;
}
