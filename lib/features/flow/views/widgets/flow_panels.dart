import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../models/flow.dart';
import 'flow_format.dart';

class FlowPanel extends StatelessWidget {
  const FlowPanel({
    super.key,
    required this.child,
    this.gradient = false,
    this.accent,
  });
  final Widget child;
  final bool gradient;
  final Color? accent;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      gradient: gradient
          ? LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: accent == null
                  ? const [
                      Color(0xFFE6F4FC),
                      Color(0xFFF5FBFF),
                      Color(0xFFE8F6F3),
                    ]
                  : [
                      accent!.withValues(alpha: .13),
                      accent!.withValues(alpha: .03),
                    ],
            )
          : null,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: AppColors.text.withValues(alpha: .04),
          blurRadius: 22,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: child,
  );
}

class FlowPriority extends StatelessWidget {
  const FlowPriority({super.key, required this.data, required this.onDetails});
  final FlowForecast data;
  final VoidCallback onDetails;
  @override
  Widget build(BuildContext context) {
    final summary = data.summary,
        peak = summary?['peakDischargeM3s'] as num?,
        date = summary?['peakDateUtc'] as String?;
    final validDate = peak != null && flowDate(date) != 'Chưa có dữ liệu';
    final trend = flowPeriodTrend(summary?['trend'] as String?);
    return FlowPanel(
      gradient: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ngày đáng chú ý nhất',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            validDate
                ? 'Dự kiến lượng nước qua ${data.name} cao nhất vào ${flowWeekday(date).toLowerCase()}'
                : 'Dự báo lượng nước qua ${data.name}',
            style: const TextStyle(
              fontSize: 22,
              height: 1.35,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          if (validDate)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(flowDate(date), style: AppTypography.label),
            ),
          if (peak != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                '${flowNumber(peak)} m³/s',
                style: const TextStyle(
                  fontSize: 36,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          if (trend != null) Text(trend, style: AppTypography.secondary),
          const SizedBox(height: 12),
          const Text(
            'Mức cảnh báo lưu lượng chi tiết ở bên dưới.',
            style: TextStyle(fontSize: 13, color: AppColors.secondaryText),
          ),
          TextButton(
            onPressed: onDetails,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.only(top: 10, bottom: 0),
            ),
            child: const Text('Xem chi tiết'),
          ),
        ],
      ),
    );
  }
}

class FlowLoading extends StatelessWidget {
  const FlowLoading({super.key});
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Đang tải dự báo',
    liveRegion: true,
    child: Column(
      children: [
        for (final height in [210.0, 112.0, 300.0])
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Container(
              height: height,
              decoration: BoxDecoration(
                color: const Color(0xFFE5EDF3),
                borderRadius: BorderRadius.circular(24),
              ),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: 14,
                    color: Colors.white.withValues(alpha: .6),
                  ),
                  const SizedBox(height: 16),
                  FractionallySizedBox(
                    widthFactor: .65,
                    alignment: Alignment.centerLeft,
                    child: Container(
                      height: 22,
                      color: Colors.white.withValues(alpha: .6),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}
