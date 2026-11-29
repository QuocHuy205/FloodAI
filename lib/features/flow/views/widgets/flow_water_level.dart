import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import 'flow_format.dart';
import 'flow_panels.dart';

// Presentation input only. The current GloFAS endpoint has no compatible
// water-level/alert datum contract; production never constructs this reading.
class WaterLevelPresentation {
  WaterLevelPresentation({
    required this.station,
    required this.datum,
    required this.source,
    required this.at,
    required this.metres,
    required this.thresholds,
    required this.forecast,
    required this.illustration,
  }) {
    if (station.isEmpty ||
        datum.isEmpty ||
        source.isEmpty ||
        thresholds.length != 3 ||
        !metres.isFinite ||
        thresholds.any((v) => !v.isFinite) ||
        !(thresholds[0] < thresholds[1] && thresholds[1] < thresholds[2])) {
      throw ArgumentError(
        'Water level needs one station, datum and three ordered thresholds',
      );
    }
  }
  final String station, datum, source;
  final DateTime at;
  final double metres;
  final List<double> thresholds;
  final bool forecast, illustration;
  int get band => metres < thresholds[0]
      ? 0
      : metres < thresholds[1]
      ? 1
      : metres < thresholds[2]
      ? 2
      : 3;
  String get roman => const ['I', 'II', 'III'][math.max(0, band - 1)];
  double get excess => metres - thresholds[math.max(0, band - 1)];
  Color get color => [
    AppColors.primary,
    const Color(0xFF856400),
    const Color(0xFFA6530A),
    metres > thresholds[2] ? const Color(0xFF9A2442) : AppColors.error,
  ][band];
  String get headline {
    if (band == 0) {
      return forecast ? 'Dự báo dưới báo động I' : 'Mực nước dưới báo động I';
    }
    if (metres > thresholds[2]) {
      return forecast
          ? 'Dự kiến trên báo động III'
          : 'Mực nước trên báo động III';
    }
    final verb = excess == 0 ? 'đạt' : 'vượt';
    return '${forecast ? 'Dự kiến' : 'Mực nước'} $verb báo động $roman';
  }
}

class FlowWaterPriority extends StatelessWidget {
  const FlowWaterPriority({super.key, required this.data, this.flowPeak});
  final WaterLevelPresentation data;
  final num? flowPeak;
  @override
  Widget build(BuildContext context) => FlowPanel(
    gradient: true,
    accent: data.color,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (data.illustration)
          const Text('Minh họa', style: AppTypography.label),
        const Text('Dự báo đáng chú ý', style: AppTypography.label),
        const SizedBox(height: 10),
        Text(
          data.headline,
          style: TextStyle(
            color: data.color,
            fontSize: 24,
            height: 1.3,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Vào ${flowDate(data.at.toIso8601String().substring(0, 10), weekday: true)}',
        ),
        Text(
          'Mực nước dự báo ${flowNumber(data.metres)} m',
          style: AppTypography.heading,
        ),
        if (data.band > 0 && data.excess > 0)
          Text(
            'Cao hơn ngưỡng báo động ${data.roman}: ${flowNumber(data.excess)} m.',
          ),
        if (flowPeak != null)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(
              'Đỉnh lượng nước trong kỳ: ${flowNumber(flowPeak)} m³/s',
              style: AppTypography.secondary,
            ),
          ),
      ],
    ),
  );
}

class FlowWaterLevelCard extends StatelessWidget {
  const FlowWaterLevelCard({super.key, this.data, this.compact = false});
  final WaterLevelPresentation? data;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final reading = data;
    if (reading == null) {
      return const FlowPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mực nước & mức báo động', style: AppTypography.title),
            SizedBox(height: 8),
            Text(
              'Chưa có dữ liệu mực nước để xác định mức báo động.',
              style: AppTypography.secondary,
            ),
          ],
        ),
      );
    }
    final first = reading.thresholds.first,
        last = reading.thresholds.last,
        pad = (last - first) * .35;
    final min = math.min(first - pad, reading.metres),
        max = math.max(last + pad, reading.metres);
    double pos(double v) => (v - min) / (max - min);
    return FlowPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (reading.illustration)
            const Text('Minh họa', style: AppTypography.label),
          const Text('Mực nước & mức báo động', style: AppTypography.title),
          Text(reading.station, style: AppTypography.secondary),
          if (!compact) ...[
            Text(
              '${flowNumber(reading.metres)} m',
              style: AppTypography.heading,
            ),
            Text(
              reading.headline,
              style: TextStyle(
                color: reading.color,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (reading.band > 0 && reading.excess > 0)
              Text(
                'Cao hơn ngưỡng báo động ${reading.roman}: ${flowNumber(reading.excess)} m.',
              ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            height: 58,
            child: LayoutBuilder(
              builder: (context, c) => Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 8,
                    height: 8,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  for (var i = 0; i < 3; i++)
                    Positioned(
                      left:
                          16 +
                          pos(reading.thresholds[i]) * (c.maxWidth - 32) -
                          24,
                      width: 48,
                      top: 0,
                      child: Column(
                        children: [
                          Container(
                            width: 2,
                            height: 22,
                            color: AppColors.secondaryText,
                          ),
                          Text(
                            'BĐ ${['I', 'II', 'III'][i]}',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  Positioned(
                    left: 16 + pos(reading.metres) * (c.maxWidth - 32) - 7,
                    top: 2,
                    child: Container(
                      width: 14,
                      height: 19,
                      decoration: BoxDecoration(
                        color: reading.color,
                        borderRadius: BorderRadius.circular(7),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Text(
            reading.forecast
                ? 'Mực nước dự báo ngày ${flowDate(reading.at.toIso8601String().substring(0, 10))}'
                : 'Mực nước ghi nhận lúc ${flowFetched(reading.at)}',
            style: AppTypography.secondary,
          ),
          Text('Nguồn: ${reading.source}', style: AppTypography.secondary),
          Text('Hệ cao độ: ${reading.datum}', style: AppTypography.secondary),
        ],
      ),
    );
  }
}
