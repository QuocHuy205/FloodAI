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
    final days = data.days;
    final index = days.indexWhere((d) => d.date == selectedDate);
    void choose(int i) => setState(() => selectedDate = days[i].date);
    final available = days.where((d) => d.discharge != null);
    final peak = available.isEmpty
        ? null
        : available.reduce((a, b) => a.discharge! >= b.discharge! ? a : b);
    final low = available.isEmpty
        ? null
        : available.reduce((a, b) => a.discharge! <= b.discharge! ? a : b);
    Widget stat(String title, String value, String? note) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(fontSize: 13, color: context.sky.onSurfaceVariant),
        ),
        const SizedBox(height: 10),
        Text(
          value,
          style: const TextStyle(
            fontSize: 23,
            letterSpacing: -.5,
            fontWeight: FontWeight.w400,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        if (note != null) ...[
          const SizedBox(height: 6),
          Text(
            note,
            style: TextStyle(fontSize: 13, color: context.sky.onSurfaceVariant),
          ),
        ],
      ],
    );
    final summary = FluidSurface(
      padding: const EdgeInsets.all(19),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FluidSectionTitle('Tổng quan'),
          const SizedBox(height: 24),
          stat(
            'Đỉnh dự báo',
            peak == null ? '—' : '${flowNumber(peak.discharge)} m³/s',
            peak == null ? null : '${flowDate(peak.date)} GMT',
          ),
          const Divider(height: 36),
          stat(
            'Xu hướng trong kỳ',
            flowTrend(data.summary?['trend'] as String?),
            null,
          ),
          const Divider(height: 36),
          stat(
            'Khoảng lưu lượng',
            low == null
                ? '—'
                : '${flowNumber(low.discharge)} – ${flowNumber(peak?.discharge)}',
            low == null ? null : 'm³/s',
          ),
        ],
      ),
    );
    String diff(int i) {
      if (i == 0 ||
          days[i].discharge == null ||
          days[i - 1].discharge == null ||
          DateTime.parse('${days[i].date}T00:00:00Z')
                  .difference(DateTime.parse('${days[i - 1].date}T00:00:00Z'))
                  .inDays !=
              1) {
        return '—';
      }
      final change = days[i].discharge! - days[i - 1].discharge!;
      return '${change > 0 ? "+" : ""}${flowNumber(change)}';
    }

    Widget cells(String date, String amount, String change) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      child: Row(
        children: [
          Expanded(child: Text(date)),
          Expanded(child: Text(amount, textAlign: TextAlign.right)),
          Expanded(child: Text(change, textAlign: TextAlign.right)),
        ],
      ),
    );
    final assessment = FlowWarningAssessment.assess(value, data.reference);
    final forecast = FluidSurface(
      padding: const EdgeInsets.all(20),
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
                  FluidSectionTitle(data.name),
                  if (widget.basinName != null)
                    Text(
                      widget.basinName!,
                      style: TextStyle(color: context.sky.onSurfaceVariant),
                    ),
                ],
              ),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (widget.followControl != null) widget.followControl!,
                  IconButton(
                    tooltip: 'Làm mới dự báo',
                    onPressed: widget.onRefresh,
                    icon: const Icon(Icons.refresh_rounded, size: 20),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Lưu lượng dự báo${day == null ? "" : " · ${flowDate(day.date)} GMT"}',
            style: TextStyle(color: context.sky.onSurfaceVariant),
          ),
          if (data.stale)
            Text('Dữ liệu cũ', style: TextStyle(color: context.sky.error)),
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text.rich(
                  TextSpan(
                    text: value == null ? 'Chưa có số liệu' : flowNumber(value),
                    children: const [
                      TextSpan(text: '  m³/s', style: TextStyle(fontSize: 19)),
                    ],
                  ),
                  style: TextStyle(
                    fontSize: value == null ? 24 : 64,
                    height: 1.1,
                    fontVariations: const [FontVariation.weight(250)],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Diễn biến ${days.length} ngày', style: AppTypography.title),
          const SizedBox(height: 12),
          if (days.isEmpty)
            const Text('Chưa có thông tin dự báo theo ngày.')
          else
            FlowChart(
              days: days,
              reference: data.reference,
              peakDate: peak?.date,
              selectedDate: selectedDate,
              onSelected: (d) => setState(() => selectedDate = d.date),
            ),
          if (days.length > 1)
            Slider(
              label: index < 0 ? null : flowDate(days[index].date),
              semanticFormatterCallback: (v) => flowDate(days[v.toInt()].date),
              divisions: days.length - 1,
              max: (days.length - 1).toDouble(),
              value: index < 0 ? 0 : index.toDouble(),
              onChanged: (v) => choose(v.round()),
            ),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(assessment.label),
              TextButton.icon(
                onPressed: () => _showAssessment(context, data, day),
                icon: const Icon(Icons.info_outline, size: 17),
                label: const Text('Hiểu cách tính'),
              ),
            ],
          ),
          const Text(
            'Dự báo mô hình tham khảo, không phải cảnh báo lũ chính thức.',
            style: TextStyle(fontSize: 13),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppResponsiveColumns(
          breakpoint: 775,
          mainFlex: 72,
          asideFlex: 28,
          main: forecast,
          aside: summary,
        ),
        if (days.isNotEmpty) ...[
          const SizedBox(height: 18),
          FluidSurface(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const FluidSectionTitle('Bảng dự báo theo ngày'),
                const SizedBox(height: 8),
                cells(
                  'Ngày GMT',
                  'Lưu lượng (m³/s)',
                  'So với hôm trước (m³/s)',
                ),
                for (final (i, d) in days.indexed) ...[
                  const Divider(height: 1),
                  Material(
                    color: i == index
                        ? context.sky.primaryContainer
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    child: Semantics(
                      selected: i == index,
                      button: true,
                      child: InkWell(
                        onTap: () => choose(i),
                        borderRadius: BorderRadius.circular(10),
                        child: cells(
                          flowDate(d.date),
                          d.discharge == null ? '—' : flowNumber(d.discharge),
                          diff(i),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        FluidSurface(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          child: ExpansionTile(
            key: const PageStorageKey('web-flow-source'),
            title: Text(flowSourceLabel(data.source)),
            subtitle: Text('Cập nhật ${flowFetched(data.fetchedAt)}'),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            childrenPadding: const EdgeInsets.only(bottom: 14),
            children: [
              for (final note in flowLocalLimitations(data)) Text(note),
              const Text(
                'Ngày dự báo theo GMT. Lưu lượng tại ô lưới mô hình không phải mực nước hoặc độ sâu ngập.',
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
