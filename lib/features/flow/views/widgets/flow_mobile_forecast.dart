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
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    sheetAnimationStyle: MobileMotion.reduced(context)
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: MobileMotion.sheet,
            reverseDuration: MobileMotion.tab,
          ),
    builder: (context) => FractionallySizedBox(
      heightFactor: .83,
      child: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            FlowWarningCard(
              title: 'Mức tham chiếu dòng chảy',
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
      _ => assessment.label,
    };
    final signalColor = switch (assessment.level) {
      0 => MobileSpec.selectedText,
      1 => const Color(0xFF8C5600),
      2 => const Color(0xFF9B4C12),
      3 => MobileColors.error,
      _ => MobileSpec.muted,
    };
    final peak = data.summary?['peakDateUtc'] as String?;
    final peakDay = data.days
        .where((candidate) => candidate.date == peak)
        .firstOrNull;
    final trend = flowPeriodTrend(data.summary?['trend'] as String?);
    final values = data.reference?.values ?? const <String, double>{};
    final p90 = values['P90'], p95 = values['P95'], p99 = values['P99'];
    final updatedClock = DateFormat(
      'HH:mm',
    ).format(data.fetchedAt.toUtc().add(const Duration(hours: 7)));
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
        Semantics(
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 6,
                children: [
                  Text('Điểm ${data.name}', style: MobileSpec.title),
                  Text(
                    flowDate(day?.date, weekday: true),
                    style: MobileSpec.metadata,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    flowNumber(amount),
                    style: TextStyle(
                      color: MobileSpec.ink,
                      fontSize: amount == null ? 22 : 44,
                      fontWeight: FontWeight.w700,
                      height: 48 / 44,
                      letterSpacing: -1,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (amount != null)
                    Text(
                      'm³/s',
                      style: MobileSpec.body.copyWith(color: MobileSpec.muted),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.circle, size: 8, color: signalColor),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      signal,
                      style: MobileSpec.metadata.copyWith(color: signalColor),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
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
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 16,
          runSpacing: 10,
          children: [
            if (peakDay?.discharge case final peakValue?)
              _summary(
                'Cao nhất kỳ dự báo',
                '${flowNumber(peakValue)} m³/s · ${flowDate(peak)}',
              ),
            _summary('Cập nhật dữ liệu', '$updatedClock · Giờ VN'),
          ],
        ),
        if (trend != null) ...[
          const SizedBox(height: 8),
          Text(trend, style: MobileSpec.metadata),
        ],
        const SizedBox(height: 18),
        const Divider(),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Mức tham chiếu dòng chảy', style: MobileSpec.title),
            TextButton(
              onPressed: () => unawaited(_showExplanation()),
              child: const Text('Giải thích'),
            ),
          ],
        ),
        if (p90 != null && p95 != null && p99 != null) ...[
          _reference(
            'Thường thấy',
            '< ${flowNumber(p90)}',
            MobileSpec.selectedText,
          ),
          _reference(
            'Mức 1',
            '${flowNumber(p90)} – < ${flowNumber(p95)}',
            const Color(0xFF8C5600),
          ),
          _reference(
            'Mức 2',
            '${flowNumber(p95)} – < ${flowNumber(p99)}',
            const Color(0xFF9B4C12),
          ),
          _reference('Mức 3', '≥ ${flowNumber(p99)}', MobileColors.error),
        ] else
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Chưa có đủ mức tham chiếu tại điểm này.',
              style: MobileSpec.metadata,
            ),
          ),
        SwitchListTile(
          key: const ValueKey('mobile-flow-inline-comparisons'),
          contentPadding: EdgeInsets.zero,
          value: _compare,
          title: const Text('Hiện đường ngưỡng'),
          onChanged: values.isEmpty
              ? null
              : (value) => setState(() => _compare = value),
        ),
        const SizedBox(height: 6),
        const Text(
          'Nguồn GloFAS qua Open-Meteo. Các mức tham chiếu mô tả xu hướng của mô hình. Cấp báo động lũ chính thức cần số liệu mực nước quan trắc.',
          style: MobileSpec.metadata,
        ),
      ],
    );
  }

  Widget _summary(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(label, style: MobileSpec.metadata),
      const SizedBox(height: 3),
      Text(value, style: MobileSpec.label),
    ],
  );

  Widget _reference(String label, String interval, Color color) => Column(
    children: [
      const Divider(),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Icon(Icons.circle, size: 8, color: color),
            const SizedBox(width: 7),
            Expanded(child: Text(label, style: MobileSpec.body)),
            Flexible(
              child: Text(
                '$interval m³/s',
                textAlign: TextAlign.end,
                style: MobileSpec.metadata,
              ),
            ),
          ],
        ),
      ),
    ],
  );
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
    child: Padding(padding: padding, child: child),
  );
}
