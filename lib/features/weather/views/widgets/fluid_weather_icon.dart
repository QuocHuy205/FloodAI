import 'package:flutter/material.dart';

import '../../presentation/weather_condition.dart';

class FluidWeatherIcon extends StatelessWidget {
  const FluidWeatherIcon({
    super.key,
    required this.code,
    required this.isDay,
    required this.size,
    required this.color,
  });

  final int? code;
  final bool? isDay;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => switch (code) {
    51 ||
    53 ||
    55 ||
    56 ||
    57 ||
    61 ||
    63 ||
    65 ||
    66 ||
    67 ||
    80 ||
    81 ||
    82 => FluidRainIcon(size: size, color: color),
    _ => Icon(
      WeatherCondition.icon(code, isDay: isDay),
      size: size,
      color: color,
    ),
  };
}

class FluidRainIcon extends StatelessWidget {
  const FluidRainIcon({super.key, required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _RainGlyph(color)),
  );
}

class _RainGlyph extends CustomPainter {
  const _RainGlyph(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final cloud = Path()
      ..moveTo(6.2, 14.4)
      ..cubicTo(1.8, 14.4, 1.6, 8.5, 6.2, 8.2)
      ..cubicTo(6.8, 4.9, 10.1, 2.9, 13.1, 4.0)
      ..cubicTo(14.8, 4.6, 16.1, 6.1, 16.6, 7.8)
      ..cubicTo(21.6, 6.7, 23.4, 14.4, 18.1, 14.4)
      ..close();
    canvas.drawPath(cloud, stroke);
    for (final x in [8.0, 12.5, 17.0]) {
      canvas.drawLine(Offset(x, 17.6), Offset(x - 1.4, 20.5), stroke);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RainGlyph oldDelegate) =>
      oldDelegate.color != color;
}
