import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

const floodLakeAsset = 'assets/auth/lake-hero.webp';

class FloodBrandMark extends StatelessWidget {
  const FloodBrandMark({super.key, this.size = 56});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: const DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.all(Radius.circular(15)),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF76B5DE), AppColors.primary, Color(0xFF00477F)],
            stops: [0, .56, 1],
          ),
        ),
        child: CustomPaint(painter: _DropPainter()),
      ),
    ),
  );
}

class _DropPainter extends CustomPainter {
  const _DropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 56, size.height / 56);
    final drop = Path()
      ..moveTo(28, 9)
      ..cubicTo(24, 16, 14, 25, 14, 32)
      ..cubicTo(14, 40, 20, 46, 28, 46)
      ..cubicTo(36, 46, 42, 40, 42, 32)
      ..cubicTo(42, 25, 32, 15, 28, 9)
      ..close();
    canvas.drawPath(drop, Paint()..color = Colors.white);
    canvas.clipPath(drop);
    canvas.drawPath(
      Path()
        ..moveTo(12, 31)
        ..cubicTo(19, 29, 24, 39, 29, 36)
        ..cubicTo(34, 33, 38, 31, 44, 30),
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DropPainter oldDelegate) => false;
}

class FloodWaves extends StatelessWidget {
  const FloodWaves({super.key, this.overPhoto = false});

  final bool overPhoto;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: ClipRect(child: CustomPaint(painter: _WavePainter(overPhoto))),
    ),
  );
}

class _WavePainter extends CustomPainter {
  const _WavePainter(this.overPhoto);

  final bool overPhoto;

  Path _crest(double w, double h, double shift, double lean) => Path()
    ..moveTo(-w * .05, h * (.35 + shift))
    ..cubicTo(
      w * .34,
      h * (.36 + shift + lean),
      w * .42,
      h * (.88 + shift),
      w * .67,
      h * (.52 + shift),
    )
    ..cubicTo(
      w * .84,
      h * (.28 + shift - lean),
      w * .9,
      h * (.24 + shift - lean),
      w * 1.06,
      h * (.17 + shift - lean),
    );

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    final colors = overPhoto
        ? const [Color(0x55B2E2FF), Color(0x995AAAD6), Color(0xAA8BC6ED)]
        : const [Color(0xAA9DD5F6), Color(0xDC48A6D9), Color(0xE1A9D5EE)];
    for (var i = 0; i < colors.length; i++) {
      final wave = _crest(w, h, i * .117, (i - 1) * .16)
        ..lineTo(w * 1.06, h)
        ..lineTo(-w * .05, h)
        ..close();
      canvas.drawPath(
        wave,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [colors[i], colors[i].withValues(alpha: .16)],
            stops: const [.24, 1],
          ).createShader(rect),
      );
    }
    final line = Paint()
      ..color = Colors.white.withValues(alpha: .65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .75;
    for (var i = 0; i < 8; i++) {
      canvas.drawPath(_crest(w, h, .22 + i * .052, .12 - i * .009), line);
    }
  }

  @override
  bool shouldRepaint(_WavePainter oldDelegate) =>
      oldDelegate.overPhoto != overPhoto;
}
