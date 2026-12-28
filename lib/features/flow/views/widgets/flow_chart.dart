import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/fluid_web_theme.dart';
import '../../../../core/theme/mobile_theme.dart';
import '../../../../shared/widgets/horizontal_scroll.dart';
import '../../models/flow.dart';
import 'flow_format.dart';
import 'flow_day_detail.dart';

const comparisonNames = {
  'P90': 'Cao hơn thường thấy',
  'P95': 'Mức cao',
  'P99': 'Mức rất cao',
};

class FlowChart extends StatefulWidget {
  const FlowChart({
    super.key,
    required this.days,
    this.reference,
    this.peakDate,
    this.selectedDate,
    this.onSelected,
    this.compact = false,
    this.showComparisons = false,
  });
  final List<FlowDay> days;
  final FlowReference? reference;
  final String? peakDate, selectedDate;
  final ValueChanged<FlowDay>? onSelected;
  final bool compact, showComparisons;
  @override
  State<FlowChart> createState() => _FlowChartState();
}

class _FlowChartState extends State<FlowChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController? _reveal = kIsWeb || widget.compact
      ? AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 520),
        )
      : null;
  bool? _reduceMotion;
  final _hovered = ValueNotifier<int?>(null);
  int selected = 0;
  bool explaining = false, comparing = false;
  bool _showTip = false;
  final explanationKey = GlobalKey();
  List<GlobalKey> dayKeys = [];
  void revealSelection() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || selected >= dayKeys.length) return;
      final context = dayKeys[selected].currentContext;
      if (context == null) return;
      Scrollable.of(
        context,
      ).position.ensureVisible(context.findRenderObject()!, alignment: .5);
    });
  }

  void select(int index) {
    if (kIsWeb && index == selected) return;
    if (widget.compact && index == selected && _showTip) return;
    setState(() {
      selected = index;
      if (widget.compact) _showTip = true;
    });
    widget.onSelected?.call(widget.days[index]);
    revealSelection();
  }

  @override
  void initState() {
    super.initState();
    reset();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!kIsWeb && !widget.compact) return;
    final reduce = widget.compact
        ? MobileMotion.reduced(context)
        : FluidLayout.reducedMotion(context);
    if (reduce == _reduceMotion) return;
    final first = _reduceMotion == null;
    _reduceMotion = reduce;
    if (reduce) {
      _reveal!.value = 1;
    } else if (first) {
      _reveal!.forward();
    }
  }

  @override
  void dispose() {
    _hovered.dispose();
    _reveal?.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant FlowChart old) {
    super.didUpdateWidget(old);
    final changed = kIsWeb || widget.compact
        ? !_sameSeries(old.days, widget.days)
        : old.days != widget.days || old.reference != widget.reference;
    if (changed) {
      reset();
      if (_hovered.value != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _hovered.value = null;
        });
      }
      if (_reduceMotion == false) _reveal?.forward(from: 0);
    } else if (old.selectedDate != widget.selectedDate) {
      final index = widget.days.indexWhere(
        (d) => d.date == widget.selectedDate,
      );
      if (index >= 0) {
        selected = index;
        revealSelection();
      }
    }
  }

  bool _sameSeries(List<FlowDay> before, List<FlowDay> after) {
    if (identical(before, after)) return true;
    if (before.length != after.length) return false;
    for (var i = 0; i < before.length; i++) {
      if (before[i].date != after[i].date ||
          before[i].discharge != after[i].discharge) {
        return false;
      }
    }
    return true;
  }

  void reset() {
    final i = widget.days.indexWhere(
      (d) => d.date == (widget.selectedDate ?? widget.peakDate),
    );
    selected = i < 0 ? 0 : i;
    dayKeys = List.generate(widget.days.length, (_) => GlobalKey());
    revealSelection();
    explaining = false;
    comparing = false;
    _showTip = false;
  }

  void explain() {
    setState(() => explaining = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && explanationKey.currentContext != null) {
        Scrollable.ensureVisible(
          explanationKey.currentContext!,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 200),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final days = widget.days;
    if (days.isEmpty) return const SizedBox.shrink();
    final references = widget.reference?.values ?? <String, double>{};
    final thresholds = comparing || widget.showComparisons
        ? references
        : <String, double>{};
    final values = days.map((d) => d.discharge).whereType<double>().toList();
    final scale = [...values, ...thresholds.values];
    final high = scale.isEmpty ? 0.0 : scale.reduce(math.max);
    final ceiling = high > 0 ? high * 1.2 : 1.0;
    final peak = values.isEmpty ? null : values.reduce(math.max);
    final day = days[selected];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!kIsWeb && !widget.compact) ...[
          const Text(
            'Chạm một ngày để xem chi tiết',
            style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
          ),
          const SizedBox(height: 14),
        ],
        LayoutBuilder(
          builder: (context, constraints) {
            final width = widget.compact
                ? constraints.maxWidth
                : math.max(
                    constraints.maxWidth,
                    math.max(300.0, days.length * 34.0 + 76),
                  );
            final epochs = days
                .map(
                  (d) => DateTime.parse(
                    '${d.date}T00:00:00Z',
                  ).millisecondsSinceEpoch,
                )
                .toList();
            final span = epochs.last - epochs.first;
            final plot = _plotRect(Size(width, 270), widget.compact);
            double plotX(int i) => span == 0
                ? plot.center.dx
                : plot.left + plot.width * (epochs[i] - epochs.first) / span;
            int nearest(double x) {
              var index = 0;
              for (var i = 1; i < days.length; i++) {
                if ((plotX(i) - x).abs() < (plotX(index) - x).abs()) index = i;
              }
              return index;
            }

            final chart = SizedBox(
              width: width,
              child: MouseRegion(
                cursor: kIsWeb ? SystemMouseCursors.precise : MouseCursor.defer,
                onHover: kIsWeb
                    ? (event) =>
                          _hovered.value = nearest(event.localPosition.dx)
                    : null,
                onExit: kIsWeb ? (_) => _hovered.value = null : null,
                child: GestureDetector(
                  key: const ValueKey('flow-interactive-plot'),
                  behavior: HitTestBehavior.opaque,
                  onTapUp: widget.compact
                      ? (event) => select(nearest(event.localPosition.dx))
                      : null,
                  onHorizontalDragUpdate: widget.compact
                      ? (event) => select(nearest(event.localPosition.dx))
                      : null,
                  onTapDown: widget.compact
                      ? null
                      : (event) => select(nearest(event.localPosition.dx)),
                  child: Semantics(
                    label:
                        'Biểu đồ lượng nước theo ngày. Chọn ngày bằng các nút bên dưới.',
                    image: true,
                    child: SizedBox(
                      width: double.infinity,
                      height: widget.compact
                          ? 270
                          : kIsWeb && constraints.maxWidth >= 720
                          ? 290
                          : 256,
                      child: ValueListenableBuilder(
                        valueListenable: _hovered,
                        builder: (context, index, _) {
                          final hovered = index != null && index < days.length
                              ? index
                              : null;
                          return Stack(
                            fit: StackFit.expand,
                            children: [
                              RepaintBoundary(
                                child: CustomPaint(
                                  painter: _FlowPainter(
                                    days,
                                    ceiling,
                                    selected,
                                    thresholds,
                                    peak,
                                    Directionality.of(context),
                                    _reveal,
                                    hovered,
                                    widget.compact,
                                    kIsWeb ? context.sky : null,
                                  ),
                                ),
                              ),
                              if (hovered != null)
                                Positioned(
                                  top: 27,
                                  left: (plotX(hovered) + 12).clamp(
                                    0.0,
                                    width - 172,
                                  ),
                                  width: 160,
                                  child: IgnorePointer(
                                    child: ExcludeSemantics(
                                      child: FluidChartTooltip(
                                        day: days[hovered],
                                      ),
                                    ),
                                  ),
                                ),
                              if (widget.compact && _showTip)
                                Positioned(
                                  top: 1,
                                  left: (plotX(selected) - 76).clamp(
                                    0.0,
                                    math.max(0.0, width - 152),
                                  ),
                                  width: math.min(152, width),
                                  child: IgnorePointer(
                                    child: ExcludeSemantics(
                                      child: FluidChartTooltip(day: day),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            );
            return widget.compact
                ? chart
                : AppHorizontalScroll(
                    scrollKey: kIsWeb
                        ? const PageStorageKey('web-flow-plot')
                        : null,
                    child: chart,
                  );
          },
        ),
        SizedBox(height: widget.compact ? 6 : 22),
        if (!widget.compact) ...[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              const Text(
                'Mức dòng chảy & chọn ngày',
                style: AppTypography.label,
              ),
              TextButton(
                onPressed: explain,
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                child: const Text(
                  'Hiểu các mức màu',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          FlowLevelBar(day: day, reference: widget.reference),
          const SizedBox(height: 14),
        ],
        SingleChildScrollView(
          key: kIsWeb ? const PageStorageKey('web-flow-date-chips') : null,
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < days.length; i++)
                Padding(
                  key: dayKeys[i],
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    key: ValueKey('flow-day-$i'),
                    showCheckmark: false,
                    avatar: widget.compact
                        ? null
                        : Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: flowSignalColor(days[i]),
                              shape: BoxShape.circle,
                            ),
                          ),
                    shape: widget.compact
                        ? MobileSpec.controlShape
                        : kIsWeb
                        ? const StadiumBorder()
                        : null,
                    side: kIsWeb
                        ? BorderSide(
                            color: selected == i
                                ? context.sky.primary
                                : context.line,
                          )
                        : null,
                    selectedColor: widget.compact
                        ? MobileColors.primary
                        : kIsWeb
                        ? context.sky.primaryContainer
                        : null,
                    backgroundColor: widget.compact
                        ? MobileSpec.secondarySurface
                        : null,
                    labelStyle: widget.compact
                        ? TextStyle(
                            color: selected == i
                                ? Colors.white
                                : MobileColors.secondary,
                          )
                        : null,
                    materialTapTargetSize: widget.compact
                        ? MaterialTapTargetSize.padded
                        : null,
                    label: Text(
                      flowDate(days[i].date),
                      semanticsLabel: kIsWeb || widget.compact
                          ? '${flowDate(days[i].date, weekday: true)}, ${days[i].discharge == null ? 'chưa có dữ liệu' : '${flowNumber(days[i].discharge)} mét khối mỗi giây'}'
                          : null,
                    ),
                    selected: selected == i,
                    onSelected: (_) => select(i),
                    tooltip:
                        '${flowDate(days[i].date, weekday: true)}. ${flowLevelLabel(days[i])}',
                  ),
                ),
            ],
          ),
        ),
        if (!kIsWeb && !widget.compact) ...[
          const SizedBox(height: 20),
          const Divider(height: 1),
          const SizedBox(height: 20),
          FlowDayDetail(
            day: day,
            peak: day.discharge == peak,
            onExplain: explain,
          ),
        ],
        if (explaining)
          Container(
            key: explanationKey,
            margin: const EdgeInsets.only(top: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceSecondary,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Hiểu biểu đồ', style: AppTypography.title),
                    ),
                    IconButton(
                      tooltip: 'Đóng giải thích',
                      onPressed: () => setState(() => explaining = false),
                      icon: const Icon(Icons.close, size: 20),
                    ),
                  ],
                ),
                const Text(
                  'Ứng dụng so sánh lượng nước dự báo với dữ liệu trước đây tại cùng điểm để nhận biết những ngày có dòng chảy cao.',
                  style: AppTypography.secondary,
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < flowLevelLabels.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 5, right: 10),
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: flowLevelColors[i],
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            flowLevelLabels[i],
                            style: AppTypography.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                SwitchListTile(
                  key: const ValueKey('flow-comparisons'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Hiện các mức so sánh',
                    style: AppTypography.label,
                  ),
                  value: comparing,
                  onChanged: references.isEmpty
                      ? null
                      : (v) => setState(() => comparing = v),
                ),
                if (references.isEmpty)
                  const Text(
                    'Chưa có thông tin về các mức so sánh.',
                    style: AppTypography.secondary,
                  ),
                if (comparing)
                  for (final e in references.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '${comparisonNames[e.key]}: ${flowNumber(e.value)} m³/s',
                        style: AppTypography.secondary,
                      ),
                    ),
                const Text(
                  'Các mức này không tương đương báo động mực nước và không dùng để kết luận địa phương sắp ngập. Màu xanh không có nghĩa là an toàn.',
                  style: AppTypography.secondary,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class FluidChartTooltip extends StatelessWidget {
  const FluidChartTooltip({super.key, required this.day});
  final FlowDay day;

  @override
  Widget build(BuildContext context) {
    final value = day.discharge;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: FluidColors.text,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Text(
          '${flowDate(day.date)} · ${value == null ? 'Chưa có dữ liệu' : '${flowNumber(value)} m³/s'}',
          style: const TextStyle(color: Colors.white, fontSize: 12),
        ),
      ),
    );
  }
}

class FlowLevelBar extends StatelessWidget {
  const FlowLevelBar({
    super.key,
    required this.day,
    this.reference,
    this.showBandLabels = false,
  });
  final FlowDay day;
  final FlowReference? reference;
  final bool showBandLabels;
  static const _bandColors = [
    Color(0xFF2296CF),
    Color(0xFFDFC558),
    Color(0xFFE99953),
    Color(0xFFD65E80),
  ];
  double? get position {
    final r = reference?.values;
    if (flowLevel(day) == null || day.discharge == null || r?.length != 3) {
      return null;
    }
    final value = day.discharge!;
    final stops = [
      0.0,
      r!['P90']!,
      r['P95']!,
      r['P99']!,
      math.max(r['P99']! * 1.3, value),
    ];
    for (var i = 1; i < stops.length; i++) {
      if (value <= stops[i]) {
        final span = stops[i] - stops[i - 1];
        return ((i - 1) + (span == 0 ? 1 : (value - stops[i - 1]) / span)) / 4;
      }
    }
    return 1;
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        height: 24,
        child: LayoutBuilder(
          builder: (context, c) {
            final at = position;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 9,
                  height: 10,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final color in _bandColors)
                          Expanded(child: ColoredBox(color: color)),
                      ],
                    ),
                  ),
                ),
                if (at != null)
                  AnimatedPositioned(
                    duration: showBandLabels
                        ? MobileMotion.reduced(context)
                              ? Duration.zero
                              : MobileMotion.control
                        : !kIsWeb || FluidLayout.reducedMotion(context)
                        ? Duration.zero
                        : FluidLayout.controlMotion,
                    curve: Curves.easeOutCubic,
                    left: (at * c.maxWidth - 7).clamp(
                      0.0,
                      math.max(0.0, c.maxWidth - 14),
                    ),
                    top: 3,
                    child: Container(
                      width: 14,
                      height: 22,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(color: AppColors.text, width: 2),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
      if (showBandLabels)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final name in ['Thường thấy', 'Mức 1', 'Mức 2', 'Mức 3'])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text(
                    name,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
          ],
        ),
      if (showBandLabels) const SizedBox(height: 8),
      Text(
        flowLevelLabel(day),
        style: TextStyle(
          color: kIsWeb && context.night
              ? Color.lerp(flowSignalColor(day), Colors.white, .58)
              : flowSignalColor(day),
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    ],
  );
}

Rect _plotRect(Size size, bool compact) => Rect.fromLTRB(
  compact ? 49 : 56,
  compact ? 48 : 28,
  size.width - (compact ? 21 : 20),
  size.height - 30,
);

class _FlowPainter extends CustomPainter {
  static final _axisNumber = NumberFormat.decimalPattern('vi');
  final ColorScheme? scheme;
  Color get _dischargeColor => scheme?.primary ?? const Color(0xFF0369A1);
  _FlowPainter(
    this.days,
    this.ceiling,
    this.selected,
    this.thresholds,
    this.peak,
    this.direction,
    this.reveal,
    this.hovered,
    this.compact,
    this.scheme,
  ) : super(repaint: reveal);
  final List<FlowDay> days;
  final double ceiling;
  final double? peak;
  final int selected;
  final Map<String, double> thresholds;
  final TextDirection direction;
  final Animation<double>? reveal;
  final int? hovered;
  final bool compact;
  @override
  void paint(Canvas canvas, Size size) {
    final plot = _plotRect(size, compact);
    final left = plot.left, right = plot.right;
    final top = plot.top, height = plot.height;
    final start = DateTime.parse('${days.first.date}T00:00:00Z');
    final span = DateTime.parse(
      '${days.last.date}T00:00:00Z',
    ).difference(start).inDays;
    double x(FlowDay d) => span == 0
        ? (left + right) / 2
        : left +
              (right - left) *
                  DateTime.parse(
                    '${d.date}T00:00:00Z',
                  ).difference(start).inDays /
                  span;
    double y(double value) => top + height * (1 - value / ceiling);
    void text(String value, Offset at, {Color? color, bool centered = false}) {
      final painter = TextPainter(
        text: TextSpan(
          text: value,
          style: TextStyle(
            fontSize: compact ? 11 : 10,
            fontFamily: compact ? 'Inter' : 'BeVietnamPro',
            color: color ?? scheme?.onSurfaceVariant ?? AppColors.secondaryText,
          ),
        ),
        textDirection: direction,
      )..layout();
      final dx = centered
          ? (at.dx - painter.width / 2).clamp(
              0.0,
              math.max(0.0, size.width - painter.width),
            )
          : at.dx;
      painter.paint(canvas, Offset(dx.toDouble(), at.dy));
      painter.dispose();
    }

    final grid = Paint()
      ..color = scheme?.outlineVariant ?? AppColors.divider
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final value = ceiling * i / 3, dy = y(value);
      canvas.drawLine(Offset(left, dy), Offset(right, dy), grid);
      text(
        compact ? _axisNumber.format(value.round()) : flowNumber(value),
        Offset(0, dy - 7),
      );
    }
    for (final e in thresholds.entries) {
      final color = flowLevelColors[['P90', 'P95', 'P99'].indexOf(e.key) + 1];
      for (double dx = left; dx < right; dx += 12) {
        canvas.drawLine(
          Offset(dx, y(e.value)),
          Offset(math.min(dx + 6, right), y(e.value)),
          Paint()
            ..color = color
            ..strokeWidth = 1.2,
        );
      }
    }
    final segments = <List<FlowDay>>[];
    List<FlowDay> current = [];
    for (final day in days) {
      if (day.discharge == null) {
        if (current.isNotEmpty) segments.add(current);
        current = [];
        continue;
      }
      if (current.isNotEmpty &&
          DateTime.parse('${day.date}T00:00:00Z')
                  .difference(DateTime.parse('${current.last.date}T00:00:00Z'))
                  .inDays !=
              1) {
        segments.add(current);
        current = [];
      }
      current.add(day);
    }
    if (current.isNotEmpty) segments.add(current);
    canvas.save();
    final fraction = Curves.easeOutCubic.transform(reveal?.value ?? 1);
    final revealEdge = left + (right - left) * fraction;
    canvas.clipRect(Rect.fromLTRB(0, 0, revealEdge + 2, size.height));
    for (final segment in segments) {
      final path = Path()
        ..moveTo(x(segment.first), y(segment.first.discharge!));
      for (final d in segment.skip(1)) {
        path.lineTo(x(d), y(d.discharge!));
      }
      if (segment.length > 1) {
        final area = Path.from(path)
          ..lineTo(x(segment.last), top + height)
          ..lineTo(x(segment.first), top + height)
          ..close();
        final fill = Paint()..color = const Color(0x142A9BCC);
        if (kIsWeb || compact) {
          fill.shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: kIsWeb
                ? [
                    _dischargeColor.withValues(alpha: .33),
                    _dischargeColor.withValues(alpha: .015),
                  ]
                : const [Color(0x29168497), Color(0x06168497)],
          ).createShader(Rect.fromLTRB(left, top, right, top + height));
        }
        canvas.drawPath(area, fill);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = _dischargeColor
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke,
      );
    }
    canvas.restore();
    if (compact) {
      final dx = x(days[selected]);
      canvas.drawLine(
        Offset(dx, plot.top),
        Offset(dx, plot.bottom),
        Paint()..color = _dischargeColor.withValues(alpha: .28),
      );
    }
    if (hovered case final index?) {
      final dx = x(days[index]);
      canvas.drawLine(
        Offset(dx, top),
        Offset(dx, top + height),
        Paint()..color = _dischargeColor.withValues(alpha: .38),
      );
    }
    for (var i = 0; i < days.length; i++) {
      final d = days[i];
      if (d.discharge != null &&
          (!(kIsWeb || compact) || x(d) <= revealEdge + 1)) {
        final at = Offset(x(d), y(d.discharge!)),
            color = kIsWeb ? _dischargeColor : flowSignalColor(d);
        if (i == selected) {
          if (!compact) {
            canvas.drawLine(
              Offset(at.dx, top),
              Offset(at.dx, top + height),
              Paint()..color = _dischargeColor.withValues(alpha: .22),
            );
          }
          canvas.drawCircle(at, 8, Paint()..color = Colors.white);
          canvas.drawCircle(
            at,
            8,
            Paint()
              ..color = _dischargeColor
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5,
          );
        }
        canvas.drawCircle(
          at,
          d.discharge == peak ? 5.5 : 3.5,
          Paint()..color = color,
        );
        if (d.discharge == peak &&
            (!compact ||
                d == days.firstWhere((day) => day.discharge == peak))) {
          if (compact) {
            text(
              'Cao nhất',
              Offset(at.dx, plot.top - 14),
              centered: true,
              color: MobileColors.pressed,
            );
          } else {
            final labelX = (at.dx - 22).clamp(left, right - 40).toDouble();
            text(
              'Cao nhất',
              Offset(labelX, 0),
              color: kIsWeb ? _dischargeColor : AppColors.primary,
            );
            canvas.drawLine(
              Offset(at.dx, 15),
              Offset(at.dx, at.dy - 8),
              Paint()..color = AppColors.primary.withValues(alpha: .5),
            );
          }
        }
      }
      final stride = math.max(
        1,
        (days.length * 39 / math.max(plot.width, 1)).ceil(),
      );
      if (!compact ||
          i == 0 ||
          i == days.length - 1 ||
          (i % stride == 0 && i < days.length - stride + 1)) {
        text(
          flowDate(d.date),
          Offset(x(d) - (compact ? 0 : 14), size.height - 20),
          centered: compact,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FlowPainter old) =>
      old.scheme != scheme ||
      old.days != days ||
      old.ceiling != ceiling ||
      old.selected != selected ||
      old.thresholds != thresholds ||
      old.peak != peak ||
      old.direction != direction ||
      old.reveal != reveal ||
      old.hovered != hovered ||
      old.compact != compact;
}
