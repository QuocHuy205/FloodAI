import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../models/flow.dart';
import 'flow_chart.dart';
import 'flow_panels.dart';
import 'flow_format.dart';
import 'flow_warning_card.dart';

class FlowForecastContent extends StatefulWidget {
  const FlowForecastContent({
    super.key,
    required this.data,
    this.basinName,
    this.onRefresh,
  });
  final FlowForecast data;
  final String? basinName;
  final VoidCallback? onRefresh;
  @override
  State<FlowForecastContent> createState() => _FlowForecastContentState();
}

class _FlowForecastContentState extends State<FlowForecastContent> {
  final chartKey = GlobalKey();
  String? selectedDate;
  @override
  void initState() {
    super.initState();
    resetSelection();
  }

  @override
  void didUpdateWidget(covariant FlowForecastContent old) {
    super.didUpdateWidget(old);
    if (old.data != widget.data) resetSelection();
  }

  void resetSelection() {
    final days = widget.data.days,
        peakDate = widget.data.summary?['peakDateUtc'];
    selectedDate = days.isEmpty ? null : days.first.date;
    if (days.any((d) => d.date == peakDate)) selectedDate = peakDate as String;
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data, onRefresh = widget.onRefresh;
    final selectedDays = data.days.where((d) => d.date == selectedDate);
    final day = selectedDays.isEmpty ? null : selectedDays.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (data.stale)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                const Text(
                  'Dữ liệu cũ',
                  style: TextStyle(
                    color: AppColors.attention,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextButton(
                  onPressed: onRefresh,
                  child: const Text('Thử cập nhật lại'),
                ),
              ],
            ),
          ),
        FlowPriority(
          data: data,
          onDetails: () => Scrollable.ensureVisible(
            chartKey.currentContext!,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 250),
            alignment: 0,
          ),
        ),
        const SizedBox(height: 16),
        FlowWarningCard(
          pointName: data.name,
          day: day,
          reference: data.reference,
        ),
        const SizedBox(height: 22),
        FlowPanel(
          key: chartKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Lượng nước những ngày tới',
                style: AppTypography.heading,
              ),
              const SizedBox(height: 6),
              const Text(
                'Lượng nước chảy qua mỗi giây (m³/s)',
                style: AppTypography.secondary,
              ),
              const SizedBox(height: 18),
              if (data.days.isEmpty)
                const Text('Chưa có thông tin dự báo theo ngày.')
              else
                FlowChart(
                  days: data.days,
                  reference: data.reference,
                  peakDate: data.summary?['peakDateUtc'] as String?,
                  selectedDate: selectedDate,
                  onSelected: (day) => setState(() => selectedDate = day.date),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        FlowPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Nguồn và cập nhật', style: AppTypography.title),
              const SizedBox(height: 8),
              const Text(
                'Nguồn: GloFAS qua Open-Meteo',
                style: AppTypography.secondary,
              ),
              Text(
                'Cập nhật: ${flowFetched(data.fetchedAt)}',
                style: AppTypography.secondary,
              ),
              const SizedBox(height: 8),
              const Text(
                'Đây là dự báo lượng nước, không phải cảnh báo ngập hoặc mức báo động mực nước.',
                style: AppTypography.secondary,
              ),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text(
                  'Xem thêm thông tin',
                  style: AppTypography.label,
                ),
                children: [
                  const Text(
                    'Ngày dự báo giữ theo lịch ngày của nguồn, không chuyển sang ngày khác theo múi giờ điện thoại.',
                    style: AppTypography.secondary,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Số liệu mô hình mô tả lượng nước tại ô lưới tham chiếu. Lượng nước cao không có nghĩa là toàn bộ địa phương sẽ ngập.',
                    style: AppTypography.secondary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
