import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/fluid_web_theme.dart';
import '../../../../core/theme/mobile_theme.dart';
import '../../../../shared/widgets/fluid_controls.dart';
import '../../../../shared/widgets/fluid_web.dart';
import '../../models/weather.dart';
import '../../presentation/weather_condition.dart';
import '../../presentation/weather_format.dart';
import 'fluid_weather_icon.dart';

class FluidHourlyForecast extends StatefulWidget {
  const FluidHourlyForecast({
    super.key,
    required this.hours,
    required this.zone,
    this.onPhoto = false,
  });

  final List<HourlyWeather> hours;
  final String zone;
  final bool onPhoto;

  @override
  State<FluidHourlyForecast> createState() => _FluidHourlyForecastState();
}

class _FluidHourlyForecastState extends State<FluidHourlyForecast> {
  final _scroll = ScrollController(keepScrollOffset: false);
  bool _rainMode = false;
  DateTime? _selected;
  DateTime? _hovered;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _move(double direction, double viewport) {
    if (!_scroll.hasClients) return;
    final next = (_scroll.offset + direction * viewport * .8).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    if (FluidLayout.reducedMotion(context)) {
      _scroll.jumpTo(next);
    } else {
      _scroll.animateTo(
        next,
        duration: FluidLayout.motion,
        curve: Curves.easeOut,
      );
    }
  }

  void _hover(DateTime? time) {
    if (_hovered == time) return;
    setState(() => _hovered = time);
  }

  void _select(DateTime time) {
    if (_selected == time) return;
    setState(() => _selected = time);
  }

  String _time(HourlyWeather hour) =>
      WeatherFormat.clock(hour.validAt, widget.zone);

  String _rain(HourlyWeather hour) =>
      WeatherFormat.number(hour.probability, unit: '%');

  @override
  Widget build(BuildContext context) {
    final hours = widget.hours;
    final time = _hovered ?? _selected;
    final index = hours.indexWhere((hour) => hour.validAt == time);
    final active = index < 0 ? 0 : index;
    final hour = hours.isEmpty ? null : hours[active];
    final onPhoto = widget.onPhoto;
    final content = LayoutBuilder(
      builder: (context, constraints) {
        final viewport = constraints.maxWidth;
        final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final baseWidth = viewport >= 660 ? 84.0 : 72.0;
        final minimumWidth = baseWidth * math.max(1.0, textScale);
        final nativeWeather = isFloodMobile && onPhoto;
        final visibleHours = math.max(
          1,
          math.min(hours.length, (viewport / minimumWidth).floor()),
        );
        final itemWidth = nativeWeather
            ? math.max(minimumWidth, viewport / visibleHours)
            : math.max(minimumWidth, viewport / math.min(8, visibleHours));
        final total = hours.length * itemWidth;
        final scrollable = total > viewport + 1;
        int at(double x) => (x / itemWidth).floor().clamp(0, hours.length - 1);
        void selectHour(int index) {
          _select(hours[index].validAt);
          if (!nativeWeather || !_scroll.hasClients) return;
          final start = index * itemWidth;
          final end = start + itemWidth;
          if (start >= _scroll.offset && end <= _scroll.offset + viewport) {
            return;
          }
          final target = (start < _scroll.offset ? start : end - viewport)
              .clamp(0.0, _scroll.position.maxScrollExtent);
          if (MobileMotion.reduced(context)) {
            _scroll.jumpTo(target);
          } else {
            _scroll.animateTo(
              target,
              duration: MobileMotion.tab,
              curve: MobileMotion.ease,
            );
          }
        }

        final behavior = ScrollConfiguration.of(context);
        return Column(
          crossAxisAlignment: onPhoto
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: onPhoto
                  ? WrapAlignment.start
                  : WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                if (onPhoto)
                  const Text(
                    'Dự báo 24 giờ',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                else
                  const FluidSectionTitle('Dự báo theo giờ'),
                if (!onPhoto && hour != null)
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final rain in [false, true])
                        ChoiceChip(
                          selected: _rainMode == rain,
                          showCheckmark: false,
                          label: Text(rain ? 'Xác suất mưa' : 'Nhiệt độ'),
                          onSelected: (_) => setState(() => _rainMode = rain),
                        ),
                    ],
                  ),
                if (hour != null)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: onPhoto
                          ? const Color(0x223D8FB7)
                          : context.sky.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      child: Text(
                        '${_time(hour)} · ${WeatherFormat.temperature(hour.temperature)} · '
                        '${hour.probability == null ? "Chưa có xác suất mưa" : "Mưa ${_rain(hour)}"}',
                        style: TextStyle(
                          color: onPhoto
                              ? const Color(0xFFD2E8F4)
                              : context.sky.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                if (scrollable && !onPhoto)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FluidIconAction(
                        label: 'Xem các giờ trước',
                        icon: Icons.chevron_left_rounded,
                        onPressed: () => _move(-1, viewport),
                      ),
                      const SizedBox(width: 4),
                      FluidIconAction(
                        label: 'Xem các giờ sau',
                        icon: Icons.chevron_right_rounded,
                        onPressed: () => _move(1, viewport),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (hour == null)
              const Text('Chưa có dữ liệu dự báo giờ.')
            else
              ScrollConfiguration(
                behavior: behavior.copyWith(
                  scrollbars: false,
                  dragDevices: {
                    ...behavior.dragDevices,
                    PointerDeviceKind.mouse,
                  },
                ),
                child: Scrollbar(
                  controller: _scroll,
                  child: SingleChildScrollView(
                    controller: _scroll,
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: total,
                      child: Column(
                        children: [
                          ExcludeSemantics(
                            child: MouseRegion(
                              onHover: (event) => _hover(
                                hours[at(event.localPosition.dx)].validAt,
                              ),
                              onExit: (_) => _hover(null),
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                excludeFromSemantics: true,
                                onTapUp: (event) =>
                                    selectHour(at(event.localPosition.dx)),
                                child: TweenAnimationBuilder<double>(
                                  key: ValueKey((
                                    hours.first.validAt,
                                    _rainMode,
                                  )),
                                  tween: Tween(begin: 0, end: 1),
                                  duration: FluidLayout.reducedMotion(context)
                                      ? Duration.zero
                                      : const Duration(milliseconds: 480),
                                  curve: Curves.easeOutCubic,
                                  builder: (context, progress, child) =>
                                      RepaintBoundary(
                                        child: CustomPaint(
                                          size: Size(total, onPhoto ? 64 : 128),
                                          painter: _TemperatureChart(
                                            hours,
                                            itemWidth,
                                            active,
                                            progress,
                                            rainMode: _rainMode,
                                            strokeColor: context.sky.primary,
                                            onPhoto: onPhoto,
                                          ),
                                        ),
                                      ),
                                ),
                              ),
                            ),
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (var i = 0; i < hours.length; i++)
                                SizedBox(
                                  width: itemWidth,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                      vertical: 4,
                                    ),
                                    child: _HourTile(
                                      hour: hours[i],
                                      time: _time(hours[i]),
                                      probability: hours[i].probability == null
                                          ? '—'
                                          : _rain(hours[i]),
                                      isDay:
                                          WeatherFormat.local(
                                                hours[i].validAt,
                                                widget.zone,
                                              ).hour >=
                                              6 &&
                                          WeatherFormat.local(
                                                hours[i].validAt,
                                                widget.zone,
                                              ).hour <
                                              18,
                                      active: i == active,
                                      onPhoto: onPhoto,
                                      onSelect: () => selectHour(i),
                                      onHover: (value) => _hover(
                                        value ? hours[i].validAt : null,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
    return onPhoto ? content : FluidSurface(child: content);
  }
}

class _HourTile extends StatelessWidget {
  const _HourTile({
    required this.hour,
    required this.time,
    required this.probability,
    required this.isDay,
    required this.active,
    required this.onPhoto,
    required this.onSelect,
    required this.onHover,
  });

  final HourlyWeather hour;
  final String time;
  final String probability;
  final bool isDay;
  final bool active;
  final bool onPhoto;
  final VoidCallback onSelect;
  final ValueChanged<bool> onHover;

  @override
  Widget build(BuildContext context) {
    final temperature = WeatherFormat.temperature(hour.temperature);
    final description = WeatherCondition.label(hour.code);
    final rain = hour.probability == null
        ? 'Chưa có xác suất mưa'
        : 'Khả năng mưa $probability';
    final radius = BorderRadius.circular(11);
    final numbers = onPhoto
        ? _numberStyle.copyWith(color: const Color(0xFFE3EDF4))
        : _numberStyle.copyWith(color: context.sky.onSurfaceVariant);
    return Semantics(
      selected: active,
      label: '$time, $description, $temperature, $rain',
      child: Material(
        borderRadius: radius,
        color: active
            ? onPhoto
                  ? const Color(0x43BBD4E3)
                  : context.sky.primaryContainer
            : Colors.transparent,
        child: InkWell(
          borderRadius: radius,
          onTap: onSelect,
          onHover: onHover,
          onFocusChange: (focused) {
            if (!focused) return;
            onSelect();
            Scrollable.ensureVisible(context, duration: Duration.zero);
          },
          child: ExcludeSemantics(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: active ? const Color(0xFFC1D9EB) : Colors.transparent,
                ),
              ),
              child: Column(
                children: [
                  Text(time, style: numbers),
                  const SizedBox(height: 5),
                  FluidWeatherIcon(
                    code: hour.code,
                    isDay: isDay,
                    color: onPhoto
                        ? const Color(0xFFC1E5F9)
                        : context.sky.primary,
                    size: 22,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    temperature,
                    style: numbers.copyWith(
                      color: onPhoto ? Colors.white : context.sky.onSurface,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(probability, style: numbers),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const _numberStyle = TextStyle(
  color: FluidColors.secondary,
  fontSize: 12,
  fontFeatures: [FontFeature.tabularFigures()],
);

class _TemperatureChart extends CustomPainter {
  const _TemperatureChart(
    this.hours,
    this.columnWidth,
    this.active,
    this.progress, {
    required this.rainMode,
    required this.strokeColor,
    required this.onPhoto,
  });

  final List<HourlyWeather> hours;
  final double columnWidth;
  final int active;
  final double progress;
  final bool rainMode;
  final Color strokeColor;
  final bool onPhoto;

  @override
  void paint(Canvas canvas, Size size) {
    final values = hours
        .map((hour) => rainMode ? hour.probability : hour.temperature)
        .whereType<double>()
        .where((value) => value.isFinite);
    if (values.isEmpty) return;
    final low = rainMode ? 0.0 : values.reduce(math.min);
    final high = rainMode ? 100.0 : values.reduce(math.max);
    final span = math.max(1.0, high - low);
    final middle = (low + high) / 2;
    final stroke = onPhoto ? const Color(0xFFACDDF7) : strokeColor;
    final line = Paint()
      ..color = stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final area = Path();
    final isolated = <Offset>[];
    Offset? previous;
    Offset? selected;
    for (var i = 0; i < hours.length; i++) {
      final value = rainMode ? hours[i].probability : hours[i].temperature;
      if (value == null || !value.isFinite) {
        previous = null;
        continue;
      }
      final normalized = .5 - (value - middle) / span;
      final point = Offset(
        (i + .5) * columnWidth,
        8 + normalized * (size.height - 20),
      );
      if (previous == null ||
          hours[i].validAt.difference(hours[i - 1].validAt) >
              const Duration(minutes: 61)) {
        area.moveTo(point.dx, point.dy);
        isolated.add(point);
      } else {
        area.lineTo(point.dx, point.dy);
        if (!onPhoto) {
          isolated.add(point);
          final fill = Path()
            ..moveTo(previous.dx, previous.dy)
            ..lineTo(point.dx, point.dy)
            ..lineTo(point.dx, size.height)
            ..lineTo(previous.dx, size.height)
            ..close();
          canvas.drawPath(
            fill,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  stroke.withValues(alpha: .26 * progress),
                  stroke.withValues(alpha: 0),
                ],
              ).createShader(Offset.zero & size),
          );
        }
      }
      if (i == active) selected = point;
      previous = point;
    }
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progress, size.height));
    canvas.drawPath(area, line);
    final pointPaint = Paint()..color = stroke;
    for (final point in isolated) {
      canvas.drawCircle(point, 2, pointPaint);
    }
    if (selected != null) {
      final guide = Paint()
        ..color = const Color(0xFFC1D9EB)
        ..strokeWidth = 1;
      canvas.drawLine(selected, Offset(selected.dx, size.height), guide);
      canvas.drawCircle(selected, 4.5, Paint()..color = Colors.white);
      canvas.drawCircle(selected, 3.15, pointPaint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TemperatureChart oldDelegate) =>
      oldDelegate.rainMode != rainMode ||
      oldDelegate.strokeColor != strokeColor ||
      oldDelegate.onPhoto != onPhoto ||
      oldDelegate.hours != hours ||
      oldDelegate.columnWidth != columnWidth ||
      oldDelegate.active != active ||
      oldDelegate.progress != progress;
}
