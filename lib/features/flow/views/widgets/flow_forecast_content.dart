import 'package:flutter/material.dart';
import 'flow_format.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../models/flow.dart';
import 'flow_chart.dart';

class FlowForecastContent extends StatelessWidget {
  const FlowForecastContent({super.key, required this.data});
  final FlowForecast data;
  @override
  Widget build(BuildContext context) {
    final summary = data.summary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (data.stale)
          AppSurface(
            child: Text(
              'Đang hiển thị dữ liệu cũ. Lần lấy thành công: ${flowFetched(data.fetchedAt)}.',
            ),
          ),
        if (data.quality != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Chất lượng: ${flowStatus(data.quality!['status'] as String)}',
            ),
          ),
        if (summary != null)
          AppSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tổng quan dự báo', style: AppTypography.heading),
                Text(summary['summaryMessage'] as String),
                const SizedBox(height: 8),
                Text(
                  'Lưu lượng đỉnh: ${flowNumber(summary['peakDischargeM3s'] as num?)} m³/s',
                ),
                Text(
                  'Ngày đạt đỉnh (UTC): ${summary['peakDateUtc'] ?? 'Chưa có dữ liệu'}',
                ),
                Text(
                  'Tín hiệu: ${flowStatus(summary['overallFlowSignal'] as String)}',
                ),
              ],
            ),
          ),
        const SizedBox(height: 20),
        Text('Dự báo theo ngày · UTC', style: AppTypography.heading),
        const SizedBox(height: 12),
        FlowChart(days: data.days),
        if (data.days.isEmpty)
          const Text('Nguồn chưa cung cấp dự báo theo ngày.'),
        for (final day in data.days)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(day.date, style: AppTypography.label),
                  Text(
                    '${flowNumber(day.discharge)} m³/s',
                    style: AppTypography.heading,
                  ),
                  Text(day.signalLabel),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        AppSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Nguồn và thời gian', style: AppTypography.heading),
              Text(data.source),
              SelectableText(data.sourceUrl),
              Text('Mô hình: ${data.modelVersion}'),
              Text('Lấy dữ liệu: ${flowFetched(data.fetchedAt)}'),
              Text('Cơ sở ngày: ${data.dayBasis} · Đơn vị nguồn: ${data.unit}'),
              const SizedBox(height: 8),
              const Text(
                'Đây là dự báo lưu lượng mô hình, không phải mực nước quan trắc hoặc cấp báo động chính thức.',
              ),
              if (data.limitations.isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text('Giới hạn do nguồn cung cấp:'),
                for (final limitation in data.limitations)
                  Text('• $limitation'),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
