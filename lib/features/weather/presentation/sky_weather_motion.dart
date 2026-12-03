import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../models/weather.dart';

/// Only the illustration moves. No animation of text, cards or navigation.
class SkyWeatherMotion extends StatefulWidget {
  const SkyWeatherMotion({
    super.key,
    required this.scene,
    required this.active,
    required this.child,
    this.precipitationOnly = false,
  });
  final WeatherScene scene;
  final bool active;
  final Widget child;
  final bool precipitationOnly;

  @override
  State<SkyWeatherMotion> createState() => SkyWeatherMotionState();
}

class SkyMotionProfile {
  const SkyMotionProfile({this.clouds = false, this.rain = 0});
  final bool clouds;
  final int rain;
  bool get hasMotion => clouds || rain > 0;

  static SkyMotionProfile forScene(WeatherScene scene) => switch (scene) {
    WeatherScene.drizzle ||
    WeatherScene.drizzleNight => const SkyMotionProfile(clouds: true, rain: 28),
    WeatherScene.rainy ||
    WeatherScene.rainyNight => const SkyMotionProfile(clouds: true, rain: 64),
    WeatherScene.heavyRain || WeatherScene.heavyRainNight =>
      const SkyMotionProfile(clouds: true, rain: 112),
    WeatherScene.storm ||
    WeatherScene.stormNight => const SkyMotionProfile(clouds: true, rain: 128),
    WeatherScene.partlyCloudy ||
    WeatherScene.partlyCloudyNight ||
    WeatherScene.cloudy ||
    WeatherScene.cloudyNight ||
    WeatherScene.overcast ||
    WeatherScene.overcastNight ||
    WeatherScene.fog ||
    WeatherScene.fogNight => const SkyMotionProfile(clouds: true),
    _ => const SkyMotionProfile(),
  };
}

class SkyWeatherMotionState extends State<SkyWeatherMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 40),
  );
  @visibleForTesting
  bool get isAnimating => _clock.isAnimating;
  @visibleForTesting
  double get phase => _clock.value;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant SkyWeatherMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.scene != oldWidget.scene) _clock.value = 0;
    _sync();
  }

  void _sync() {
    final profile = SkyMotionProfile.forScene(widget.scene);
    final wanted =
        widget.active &&
        (widget.precipitationOnly ? profile.rain > 0 : profile.hasMotion);
    if (wanted && !_clock.isAnimating) {
      _clock.repeat();
    } else if (!wanted) {
      _clock.stop();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = SkyMotionProfile.forScene(widget.scene);
    if (!widget.active ||
        (widget.precipitationOnly ? profile.rain == 0 : !profile.hasMotion)) {
      return widget.child;
    }
    return RepaintBoundary(
      child: ClipRect(
        child: LayoutBuilder(
          builder: (context, box) => Stack(
            fit: StackFit.expand,
            children: [
              if (widget.precipitationOnly)
                widget.child
              else
                AnimatedBuilder(
                  animation: _clock,
                  child: widget.child,
                  builder: (context, child) {
                    final wave = _clock.value * math.pi * 2;
                    return Transform.translate(
                      offset: Offset(
                        math.sin(wave) * box.maxWidth * .012,
                        math.sin(wave * 2) * box.maxHeight * .003,
                      ),
                      child: Transform.scale(scale: 1.04, child: child),
                    );
                  },
                ),
              if (profile.rain > 0)
                IgnorePointer(
                  child: CustomPaint(
                    painter: RainStreakPainter(_clock, profile.rain),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Continuous depth-varied streaks, not dots or flashing particles.
/// Repaints the illustration only; deterministic layout avoids frame jitter.
class RainStreakPainter extends CustomPainter {
  RainStreakPainter(this.clock, this.count) : super(repaint: clock);
  final Animation<double> clock;
  final int count;
  static final _drops = List.generate(128, (i) {
    final random = math.Random(731 + i * 97);
    return (
      x: random.nextDouble(),
      y: random.nextDouble(),
      depth: .35 + random.nextDouble() * .65,
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    final phase = clock.value;
    final paint = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < count; i++) {
      final drop = _drops[i];
      // Integer cycles close seamlessly at the controller's loop boundary.
      final cycles = 14 + (drop.depth * 14).round();
      final y = ((drop.y + phase * cycles) % 1) * (size.height + 44) - 22;
      final x = drop.x * (size.width + 40) - 20 - y * .035;
      final length = 7 + drop.depth * (count >= 112 ? 20 : 12);
      final start = Offset(x, y), end = Offset(x - length * .12, y + length);
      paint
        ..strokeWidth = .45 + drop.depth * .6
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: .07 + drop.depth * .13),
          ],
        ).createShader(Rect.fromPoints(start, end).inflate(1));
      canvas.drawLine(start, end, paint);
    }
  }

  @override
  bool shouldRepaint(covariant RainStreakPainter oldDelegate) =>
      oldDelegate.count != count || oldDelegate.clock != clock;
}
