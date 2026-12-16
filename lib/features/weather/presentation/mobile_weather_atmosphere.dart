import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/weather.dart';

/// Visual-only selection so the forecast's original WMO code and label stay
/// intact. Light showers use moving rain, while true drizzle stays finer.
WeatherScene mobileWeatherScene(WeatherScene scene, int? code) =>
    code == 61 || code == 80
    ? switch (scene) {
        WeatherScene.drizzle => WeatherScene.rainy,
        WeatherScene.drizzleNight => WeatherScene.rainyNight,
        _ => scene,
      }
    : scene;

class MobileWeatherAtmosphere extends StatefulWidget {
  const MobileWeatherAtmosphere({super.key, required this.scene, this.weather});

  final WeatherScene scene;
  final CurrentWeather? weather;
  static bool supports(WeatherScene scene) => _Rain.forScene(scene) != null;

  @override
  State<MobileWeatherAtmosphere> createState() =>
      _MobileWeatherAtmosphereState();
}

class _MobileWeatherAtmosphereState extends State<MobileWeatherAtmosphere>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  )..repeat();

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rain = _Rain.forScene(widget.scene, code: widget.weather?.code);
    if (rain == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _AtmospherePainter(
            _clock,
            rain,
            windSpeed: widget.weather?.windSpeed,
            windDirection: widget.weather?.windDirection,
          ),
          willChange: true,
          size: Size.infinite,
        ),
      ),
    );
  }
}

enum _Rain {
  drizzle(22, 9, 14, .08, .27),
  light(30, 13, 18, .12, .34),
  rain(40, 18, 22, .16, .41),
  heavy(52, 23, 27, .21, .49),
  storm(60, 27, 30, .26, .54);

  const _Rain(this.density, this.length, this.cycles, this.slant, this.alpha);
  final int density, length, cycles;
  final double slant, alpha;

  static _Rain? forScene(WeatherScene scene, {int? code}) => switch (scene) {
    WeatherScene.drizzle || WeatherScene.drizzleNight => drizzle,
    WeatherScene.rainy ||
    WeatherScene.rainyNight when code == 61 || code == 80 => light,
    WeatherScene.rainy || WeatherScene.rainyNight => rain,
    WeatherScene.heavyRain || WeatherScene.heavyRainNight => heavy,
    WeatherScene.storm || WeatherScene.stormNight => storm,
    _ => null,
  };
}

enum _RainDepth {
  distant(1.1, .55, .50, .55, .43),
  middle(.78, 1, .81, .90, .74),
  near(.38, 1.50, 1.07, 1.35, 1);

  const _RainDepth(
    this.population,
    this.length,
    this.speed,
    this.width,
    this.opacity,
  );
  final double population, length, speed, width, opacity;
}

class _AtmospherePainter extends CustomPainter {
  _AtmospherePainter(
    this.clock,
    this.rain, {
    double? windSpeed,
    double? windDirection,
  }) : slant = windSpeed != null && windSpeed.isFinite
           ? (windSpeed.clamp(0.0, 60.0) / 95) *
                 (windDirection != null && windDirection.isFinite
                     ? -math.sin(windDirection * math.pi / 180)
                     : 1)
           : -rain.slant,
       super(repaint: clock);

  final Animation<double> clock;
  final _Rain rain;
  final double slant;
  final Paint _paint = Paint();
  // Each band reuses one array for tails and one for brighter drop heads.
  late final _bands = [
    for (final depth in _RainDepth.values)
      (
        depth: depth,
        tails: Float32List((rain.density * depth.population).round() * 4),
        heads: Float32List((rain.density * depth.population).round() * 4),
      ),
  ];
  static final _seeds = List.generate(
    _RainDepth.values.fold(
      0,
      (sum, depth) => sum + (_Rain.storm.density * depth.population).round(),
    ),
    (index) {
      final random = math.Random(4109 + 79 * index);
      return (random.nextDouble(), random.nextDouble(), random.nextDouble());
    },
  );

  @override
  void paint(Canvas canvas, Size size) {
    final phase = clock.value;
    final span = size.height + 136;
    final width = size.width + 80;
    final breeze = slant + math.sin(phase * 2 * math.pi) * rain.slant * .22;
    var seed = 0;
    for (final (:depth, :tails, :heads) in _bands) {
      for (var i = 0; i < heads.length; i += 4) {
        final (u, v, variation) = _seeds[seed++];
        final cycles = (rain.cycles * depth.speed + 5 * variation).round();
        final y = ((v + phase * cycles) % 1) * span - 68;
        final lean = breeze + (variation - .5) * .12;
        final x = ((u * width + y * lean) % width) - 40;
        final length = rain.length * depth.length * (.68 + .64 * variation);
        final split = length * .42;
        tails[i] = x - length * lean;
        tails[i + 1] = y - length;
        tails[i + 2] = x - split * lean;
        tails[i + 3] = y - split;
        heads[i] = tails[i + 2];
        heads[i + 1] = tails[i + 3];
        heads[i + 2] = x;
        heads[i + 3] = y;
      }
      final alpha = rain.alpha * depth.opacity;
      _paint
        ..color = const Color(0xFFC5DCEB).withValues(alpha: alpha * .42)
        ..strokeWidth = depth.width * .76
        ..strokeCap = StrokeCap.butt;
      canvas.drawRawPoints(ui.PointMode.lines, tails, _paint);
      _paint
        ..color = const Color(0xFFE4F0F8).withValues(alpha: alpha)
        ..strokeWidth = depth.width
        ..strokeCap = StrokeCap.round;
      canvas.drawRawPoints(ui.PointMode.lines, heads, _paint);
    }
  }

  @override
  bool shouldRepaint(covariant _AtmospherePainter oldDelegate) =>
      rain != oldDelegate.rain ||
      clock != oldDelegate.clock ||
      slant != oldDelegate.slant;
}
