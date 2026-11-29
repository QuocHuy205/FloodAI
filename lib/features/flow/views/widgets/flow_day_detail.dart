import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../models/flow.dart';
import 'flow_format.dart';

const flowLevelColors = [
  Color(0xFF0369A1),
  Color(0xFF8A6900),
  Color(0xFFA6530A),
  Color(0xFFAA3153),
];
const flowLevelLabels = [
  'Chưa chạm ngưỡng dòng chảy cao',
  'Cao hơn thường thấy',
  'Dòng chảy cao',
  'Dòng chảy rất cao',
];
int? flowLevel(FlowDay day) => day.discharge == null
    ? null
    : switch (day.signal) {
        'NORMAL_FLOW' || 'NORMAL' => 0,
        'ELEVATED_FLOW' => 1,
        'HIGH_FLOW' => 2,
        'EXTREME_FLOW_SIGNAL' || 'EXTREME_FLOW' => 3,
        'UNKNOWN' => null,
        _ => switch (day.exceededThreshold) {
          'P90' => 1,
          'P95' => 2,
          'P99' => 3,
          _ => null,
        },
      };
Color flowSignalColor(FlowDay day) => flowLevel(day) == null
    ? AppColors.secondaryText
    : flowLevelColors[flowLevel(day)!];
String flowLevelLabel(FlowDay day) => flowLevel(day) == null
    ? 'Chưa đủ thông tin'
    : flowLevelLabels[flowLevel(day)!];
String flowDayComment(FlowDay day) => switch (flowLevel(day)) {
  0 => 'Lượng nước dự kiến chưa chạm ngưỡng dòng chảy cao tại điểm này.',
  1 => 'Lượng nước dự kiến cao hơn thường thấy tại điểm này.',
  2 => 'Dự kiến có dòng chảy cao tại điểm dự báo.',
  3 => 'Dự kiến có dòng chảy rất cao tại điểm dự báo.',
  _ => 'Chưa đủ thông tin để đánh giá dòng chảy ngày này.',
};

class FlowDayDetail extends StatelessWidget {
  const FlowDayDetail({
    super.key,
    required this.day,
    this.peak = false,
    this.onExplain,
  });
  final FlowDay day;
  final bool peak;
  final VoidCallback? onExplain;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(flowDate(day.date, weekday: true), style: AppTypography.label),
        const SizedBox(height: 10),
        Text(
          day.discharge == null
              ? 'Chưa có thông tin'
              : '${flowNumber(day.discharge)} m³/s',
          style: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          flowDayComment(day),
          style: TextStyle(color: flowSignalColor(day), height: 1.5),
        ),
        if (onExplain != null)
          TextButton(
            onPressed: onExplain,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              alignment: Alignment.centerLeft,
            ),
            child: const Text('Vì sao ngày này đáng chú ý?'),
          ),
      ],
    ),
  );
}
