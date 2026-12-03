import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/mobile_theme.dart';
import '../../../../shared/widgets/data_state.dart';
import '../../models/flow.dart';
import '../../models/flow_warning.dart';
import 'flow_chart.dart';
import 'flow_format.dart';
import 'flow_warning_card.dart';

class MobileFlowForecast extends StatefulWidget {
  const MobileFlowForecast({
    super.key,
    required this.data,
    this.refreshFailed,
    required this.onRefresh,
  });

  final FlowForecast data;
  final String? refreshFailed;
  final VoidCallback? onRefresh;

  @override
  State<MobileFlowForecast> createState() => _MobileFlowForecastState();
}

class _MobileFlowForecastState extends State<MobileFlowForecast> {
  String? _date;
  bool _compare = false;

  FlowDay? get _day {
    final data = widget.data;
    final date = _date ?? data.summary?['peakDateUtc'];
    return data.days.where((day) => day.date == date).firstOrNull ??
        data.days.firstOrNull;
  }

  @override
  void didUpdateWidget(covariant MobileFlowForecast oldWidget) {
    super.didUpdateWidget(oldWidget);
    final data = widget.data;
    if (oldWidget.data.code != data.code) {
      _date = null;
      _compare = false;
    } else if (_date != null && !data.days.any((day) => day.date == _date)) {
      _date = null;
    }
  }

  Future<void> _showExplanation() => showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    sheetAnimationStyle: MobileMotion.reduced(context)
        ? AnimationStyle.noAnimation
        : null,
    builder: (context) => FractionallySizedBox(
      heightFactor: .83,
      child: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            FlowWarningCard(
              pointName: widget.data.name,
              day: _day,
              reference: widget.data.reference,
              initiallyExpanded: true,
            ),
            SwitchListTile(
              key: const ValueKey('mobile-flow-comparisons'),
              value: _compare,
              title: const Text('Hiện các mức so sánh trên biểu đồ'),
              onChanged: widget.data.reference?.values.isNotEmpty == true
                  ? (value) {
                      setState(() => _compare = value);
                      Navigator.pop(context);
                    }
                  : null,
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final day = _day;
    final data = widget.data;
    final amount = day?.discharge;
    final assessment = FlowWarningAssessment.assess(amount, data.reference);
    final signal = switch (assessment.level) {
      0 => 'Trong khoảng thường thấy',
      1 => 'Mức 1 · Cao hơn thường thấy',
      2 => 'Mức 2 · Lưu lượng cao',
      3 => 'Mức 3 · Lưu lượng rất cao',
      _ => assessment.label,
    };
    final signalColor = switch (assessment.level) {
      0 => MobileColors.pressed,
      1 => const Color(0xFF7B5800),
      2 => const Color(0xFF9B4C12),
      3 => const Color(0xFFA02A49),
      _ => MobileColors.secondary,
    };
    final peak = data.summary?['peakDateUtc'] as String?;
    final trend = flowPeriodTrend(data.summary?['trend'] as String?);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (data.stale || widget.refreshFailed != null) ...[
          InlineNotice(
            message: [
              if (data.stale) 'Dữ liệu cũ · ${flowFetched(data.fetchedAt)}',
              if (widget.refreshFailed case final error?) error,
            ].join('\n'),
            action: widget.onRefresh,
          ),
          const SizedBox(height: 12),
        ],
        MobileFlowPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                liveRegion: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        Text(
                          flowDate(day?.date, weekday: true),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Container(
                          decoration: ShapeDecoration(
                            color: signalColor.withValues(alpha: .10),
                            shape: const StadiumBorder(),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          child: Text(
                            signal,
                            style: TextStyle(
                              color: signalColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          flowNumber(amount),
                          style: TextStyle(
                            color: MobileColors.ink,
                            fontSize: amount == null ? 23 : 44,
                            fontWeight: FontWeight.w700,
                            height: 1.15,
                            letterSpacing: amount == null ? 0 : -1.5,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (amount != null)
                          const Text(
                            'm³/s',
                            style: TextStyle(
                              color: MobileColors.pressed,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (data.days.isNotEmpty)
                FlowChart(
                  compact: true,
                  days: data.days,
                  reference: data.reference,
                  peakDate: peak,
                  selectedDate: day?.date,
                  showComparisons: _compare,
                  onSelected: (value) => setState(() => _date = value.date),
                ),
              const Divider(height: 22),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                runSpacing: 6,
                children: [
                  if (peak != null)
                    Text(
                      'Cao nhất ${flowDate(peak)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  if (trend != null)
                    Text(trend, style: Theme.of(context).textTheme.bodySmall),
                  Text(
                    'Cập nhật ${DateFormat('HH:mm').format(data.fetchedAt.toUtc().add(const Duration(hours: 7)))} · Giờ VN',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        MobileFlowPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                children: [
                  Text(
                    'Mức tham chiếu dòng chảy',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  TextButton(
                    onPressed: () => unawaited(_showExplanation()),
                    child: const Text('Giải thích'),
                  ),
                ],
              ),
              if (day != null) ...[
                FlowLevelBar(
                  day: day,
                  reference: data.reference,
                  showBandLabels: true,
                ),
                const SizedBox(height: 9),
              ],
              Text(
                'Dữ liệu mô hình GloFAS qua Open-Meteo dùng để tham khảo xu hướng dòng chảy. Cấp báo động lũ chính thức cần số liệu mực nước quan trắc.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              Text(
                flowFetched(data.fetchedAt),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class MobileFlowPanel extends StatelessWidget {
  const MobileFlowPanel({
    super.key,
    this.padding = const EdgeInsets.all(16),
    required this.child,
  });

  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: MobileColors.surface,
    borderRadius: BorderRadius.circular(18),
    child: Padding(padding: padding, child: child),
  );
}
