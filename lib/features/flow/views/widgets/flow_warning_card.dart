import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../models/flow.dart';
import '../../models/flow_warning.dart';
import 'flow_format.dart';
import 'flow_panels.dart';

String flowWarningNumber(double value) =>
    NumberFormat('#,##0.00', 'vi').format(value);
String flowWarningExcess(double value) =>
    value > 0 && value < .01 ? '< 0,01' : flowWarningNumber(value);
String flowWarningPercent(double value) => value > 0 && value < .1
    ? '< 0,1'
    : NumberFormat('#,##0.0', 'vi').format(value);

class FlowWarningCard extends StatelessWidget {
  const FlowWarningCard({
    super.key,
    required this.pointName,
    required this.day,
    required this.reference,
    this.initiallyExpanded = false,
    this.title,
  });
  final String pointName;
  final FlowDay? day;
  final FlowReference? reference;
  final bool initiallyExpanded;
  final String? title;
  FlowWarningAssessment get assessment =>
      FlowWarningAssessment.assess(day?.discharge, reference);
  @override
  Widget build(BuildContext context) {
    final result = assessment;
    final color = switch (result.level) {
      1 => const Color(0xFF856400),
      2 => const Color(0xFFB45309),
      3 => const Color(0xFFB42B50),
      _ => AppColors.primary,
    };
    return Semantics(
      liveRegion: true,
      child: FlowPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title ??
                  (kIsWeb
                      ? 'Tín hiệu tham chiếu'
                      : 'Mức cảnh báo lưu lượng của app'),
              style: AppTypography.title,
            ),
            const SizedBox(height: 8),
            Text(
              day == null
                  ? pointName
                  : '$pointName · ${flowDate(day!.date, weekday: true)}',
              style: AppTypography.secondary,
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (result.reached)
                  Padding(
                    padding: const EdgeInsets.only(top: 5, right: 10),
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                Expanded(
                  child: Text(
                    result.label,
                    style: TextStyle(
                      fontSize: 22,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
            if (!kIsWeb && day?.discharge != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'Lưu lượng dự báo: ${flowWarningNumber(day!.discharge!)} m³/s',
                  style: AppTypography.label,
                ),
              ),
            if (result.reached) ...[
              const SizedBox(height: 10),
              Text(
                'Ngưỡng Mức ${result.level}: ${flowWarningNumber(result.threshold!)} m³/s',
                style: AppTypography.secondary,
              ),
              const SizedBox(height: 6),
              Text(
                result.excess == 0
                    ? 'Đạt ngưỡng Mức ${result.level}.'
                    : 'Vượt ngưỡng Mức ${result.level}: ${flowWarningExcess(result.excess!)} m³/s${result.percent == null ? '' : ' (${flowWarningPercent(result.percent!)}%)'}.',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                ),
              ),
              if (result.percent == null)
                const Text(
                  'Không tính tỷ lệ vượt khi ngưỡng bằng 0.',
                  style: AppTypography.secondary,
                ),
            ] else if (result.level == 0) ...[
              const SizedBox(height: 8),
              Text(
                'Còn ${flowWarningNumber(result.distanceToFirst!)} m³/s để chạm Mức 1.',
                style: AppTypography.secondary,
              ),
            ] else
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Chưa đủ dữ liệu dự báo hoặc mức so sánh tại điểm này.',
                  style: AppTypography.secondary,
                ),
              ),
            ExpansionTile(
              initiallyExpanded: initiallyExpanded,
              tilePadding: EdgeInsets.zero,
              title: const Text('Hiểu cách tính', style: AppTypography.label),
              children: [
                const Text(
                  'App chọn mức cao nhất mà lưu lượng dự báo đã chạm. Mỗi điểm có bộ mức so sánh riêng.',
                  style: AppTypography.secondary,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Phần vượt = lưu lượng dự báo − ngưỡng của mức đã chạm. Tỷ lệ vượt = phần vượt ÷ ngưỡng đó × 100%.',
                  style: AppTypography.secondary,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Đây là mức cảnh báo lưu lượng do app phân loại theo lịch sử mô hình, không phải báo động mực nước I, II, III.',
                  style: AppTypography.secondary,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
