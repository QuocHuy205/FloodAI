import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/fluid_web_theme.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../../../shared/widgets/fluid_web.dart';
import '../../models/flow.dart';
import '../../models/flow_warning.dart';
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
    this.followControl,
  });
  final FlowForecast data;
  final String? basinName;
  final VoidCallback? onRefresh;
  final Widget? followControl;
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
    if (old.data != widget.data &&
        (!kIsWeb ||
            old.data.code != widget.data.code ||
            !widget.data.days.any((day) => day.date == selectedDate))) {
      resetSelection();
    }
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
    if (kIsWeb) return _buildWeb(context, data, day);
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
        AppResponsiveColumns(
          mainFlex: 1,
          asideFlex: 1,
          main: FlowPriority(
            data: data,
            onDetails: () => Scrollable.ensureVisible(
              chartKey.currentContext!,
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 250),
              alignment: 0,
            ),
          ),
          aside: FlowWarningCard(
            pointName: data.name,
            day: day,
            reference: data.reference,
          ),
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
              Text(
                'Nguồn: ${flowSourceLabel(data.source)}',
                style: AppTypography.secondary,
              ),
              Text(
                'Cập nhật: ${flowFetched(data.fetchedAt)}',
                style: AppTypography.secondary,
              ),
              for (final note in flowLocalLimitations(data))
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('• $note', style: AppTypography.secondary),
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

  Widget _buildWeb(BuildContext context, FlowForecast data, FlowDay? day) {
    final value = day?.discharge;
    final trend = flowPeriodTrend(data.summary?['trend'] as String?);
    final assessment = FlowWarningAssessment.assess(value, data.reference);
    final signalColor = switch (assessment.level) {
      1 => const Color(0xFF795109),
      2 => const Color(0xFF9F4808),
      3 => FluidColors.error,
      0 => const Color(0xFF16646F),
      _ => FluidColors.secondary,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FluidSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.basinName case final name?)
                        Text(
                          name,
                          style: const TextStyle(
                            color: FluidColors.hydrology,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      Text(
                        'Cập nhật ${flowFetched(data.fetchedAt)}',
                        style: const TextStyle(
                          color: FluidColors.secondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 3,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      TextButton.icon(
                        onPressed: () => _showAssessment(context, data, day),
                        icon: const Icon(Icons.info_outline_rounded, size: 17),
                        label: const Text('Hiểu cách tính'),
                      ),
                      if (widget.followControl case final follow?) follow,
                      IconButton(
                        tooltip: 'Làm mới dự báo',
                        onPressed: widget.onRefresh,
                        color: FluidColors.active,
                        icon: const Icon(Icons.refresh_rounded, size: 21),
                      ),
                    ],
                  ),
                ],
              ),
              if (data.stale)
                const Text(
                  'Dữ liệu cũ',
                  style: TextStyle(
                    color: Color(0xFF795109),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              const SizedBox(height: 8),
              Semantics(header: true, child: FluidSectionTitle(data.name)),
              const SizedBox(height: 18),
              Semantics(
                liveRegion: true,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 20,
                  runSpacing: 12,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          day == null
                              ? 'Lưu lượng dự báo'
                              : flowDate(day.date, weekday: true),
                          style: const TextStyle(
                            color: FluidColors.secondary,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (value == null)
                          const FluidSectionTitle('Chưa có số liệu')
                        else
                          Text.rich(
                            TextSpan(
                              text: flowNumber(value),
                              children: const [
                                TextSpan(
                                  text: ' m³/s',
                                  style: TextStyle(fontSize: 17),
                                ),
                              ],
                            ),
                            style: TextStyle(
                              color: FluidColors.text,
                              fontSize: FluidLayout.wide(context) ? 48 : 35,
                              height: 1.1,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        if (trend != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            trend,
                            style: const TextStyle(
                              color: FluidColors.secondary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ],
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 250),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: signalColor.withValues(alpha: .09),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              child: Text(
                                assessment.label,
                                style: TextStyle(
                                  color: signalColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'Tín hiệu tham chiếu, không phải cảnh báo lũ chính thức.',
                            style: TextStyle(
                              color: FluidColors.secondary,
                              fontSize: 11,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Divider(height: 1),
              ),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                children: [
                  Semantics(
                    header: true,
                    child: const Text(
                      'Dự báo lưu lượng theo ngày (m³/s)',
                      style: AppTypography.title,
                    ),
                  ),
                  if (day != null && value != null)
                    Text(
                      '${flowDate(day.date)} · ${flowNumber(value)} m³/s',
                      style: const TextStyle(
                        color: FluidColors.active,
                        fontSize: 12,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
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
        const SizedBox(height: 16),
        FluidSurface(
          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 12),
          child: ExpansionTile(
            key: const PageStorageKey('web-flow-source'),
            tilePadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.science_outlined,
              color: FluidColors.hydrology,
              size: 20,
            ),
            title: Text(
              flowSourceLabel(data.source),
              style: AppTypography.label,
            ),
            subtitle: const Text(
              'Dự báo mô hình tham khảo xu hướng dòng chảy.',
            ),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            childrenPadding: const EdgeInsets.only(bottom: 8),
            children: [
              for (final note in flowLocalLimitations(data)) ...[
                Text('• $note', style: AppTypography.secondary),
                const SizedBox(height: 6),
              ],
              const Text(
                'Ngày dự báo theo lịch ngày của nguồn. Giờ cập nhật hiển thị theo giờ Việt Nam (UTC+7).',
                style: AppTypography.secondary,
              ),
              const SizedBox(height: 6),
              const Text(
                'Số liệu lượng nước tại ô lưới tham chiếu không phải số đo mực nước hoặc độ sâu ngập.',
                style: AppTypography.secondary,
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showAssessment(
    BuildContext context,
    FlowForecast data,
    FlowDay? day,
  ) => showFluidDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: const Text('Cách tính tín hiệu tham chiếu'),
      // AlertDialog.constraints only exists in newer Flutter; ConstrainedBox keeps 3.32.5 compiling.
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: FlowWarningCard(
          pointName: data.name,
          day: day,
          reference: data.reference,
          initiallyExpanded: true,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Đóng'),
        ),
      ],
    ),
  );
}
