import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../models/flow.dart';
import 'flow_format.dart' show flowNumber;

class FlowChart extends StatelessWidget {
  const FlowChart({super.key, required this.days});
  final List<FlowDay> days;
  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) return const SizedBox.shrink();
    final values = days.map((d) => d.discharge);
    final low = values.reduce((a, b) => a < b ? a : b);
    final high = values.reduce((a, b) => a > b ? a : b);
    return Semantics(
      label:
          'Biểu đồ lưu lượng từ ${days.first.date} đến ${days.last.date}, '
          'thấp nhất ${flowNumber(low)}, cao nhất ${flowNumber(high)} mét khối mỗi giây. '
          'Số liệu từng ngày ở bên dưới.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Khoảng lưu lượng: ${flowNumber(low)}–${flowNumber(high)} m³/s',
            style: AppTypography.secondary,
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 150,
            child: CustomPaint(painter: _FlowPainter(days, low, high)),
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            children: [Text(days.first.date), Text(days.last.date)],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _FlowPainter extends CustomPainter {
  _FlowPainter(this.days, this.low, this.high);
  final List<FlowDay> days;
  final double low, high;
  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    final dot = Paint()..color = AppColors.primary;
    final grid = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    for (var i = 0; i < 3; i++) {
      final y = 8 + (size.height - 16) * i / 2;
      canvas.drawLine(Offset(8, y), Offset(size.width - 8, y), grid);
    }
    final start = DateTime.parse('${days.first.date}T00:00:00Z'),
        end = DateTime.parse('${days.last.date}T00:00:00Z');
    final range = end.difference(start).inDays;
    final path = Path();
    for (var i = 0; i < days.length; i++) {
      final x = range == 0
          ? size.width / 2
          : 8 +
                (size.width - 16) *
                    DateTime.parse(
                      '${days[i].date}T00:00:00Z',
                    ).difference(start).inDays /
                    range;
      final y = high == low
          ? size.height / 2
          : size.height -
                8 -
                (size.height - 16) * (days[i].discharge - low) / (high - low);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      canvas.drawCircle(Offset(x, y), 3, dot);
    }
    canvas.drawPath(path, line);
  }

  @override
  bool shouldRepaint(covariant _FlowPainter old) =>
      old.days != days || old.low != low || old.high != high;
}
