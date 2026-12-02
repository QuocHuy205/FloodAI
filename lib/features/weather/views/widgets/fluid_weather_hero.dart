import 'package:flutter/material.dart';

import '../../../../core/theme/fluid_web_theme.dart';
import '../../models/weather.dart';
import '../../presentation/sky_weather_motion.dart';
import '../../presentation/weather_condition.dart';
import '../../presentation/weather_format.dart';
import '../../presentation/weather_media.dart';
import '../../presentation/weather_period.dart';
import 'fluid_weather_icon.dart';
import 'weather_background.dart';

class FluidWeatherHero extends StatefulWidget {
  const FluidWeatherHero({
    super.key,
    required this.current,
    required this.today,
    required this.areaName,
    required this.rain,
    required this.onSelect,
    this.onLocate,
    this.locating = false,
  });

  final CurrentWeather current;
  final DailyWeather? today;
  final String areaName;
  final HourlyWeather? rain;
  final VoidCallback onSelect;
  final VoidCallback? onLocate;
  final bool locating;

  @override
  State<FluidWeatherHero> createState() => _FluidWeatherHeroState();
}

class _FluidWeatherHeroState extends State<FluidWeatherHero> {
  bool _paused = false;

  @override
  Widget build(BuildContext context) {
    final current = widget.current;
    final period = weatherPeriod(
      validAt: current.validAt,
      timeZone: current.timeZone,
      isDay: current.isDay,
    );
    final scene = weatherScene(
      current.code,
      current.isDay,
      validAt: current.validAt,
      timeZone: current.timeZone,
    );
    final hasMotion =
        !FluidLayout.reducedMotion(context) &&
        (WeatherMedia.forWebSky(scene, period).video != null ||
            SkyMotionProfile.forScene(scene).hasMotion);
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: WeatherBackground(
        webHero: true,
        scene: scene,
        period: period,
        animate: hasMotion && !_paused,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 760;
            final inset = wide ? 36.0 : 20.0;
            return Padding(
              padding: EdgeInsets.all(inset),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OutlinedButton(
                        key: const ValueKey('fluid-weather-area'),
                        style: _heroButtonStyle,
                        onPressed: widget.onSelect,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.location_on_outlined, size: 18),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                widget.areaName,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 7),
                            const Icon(Icons.expand_more_rounded, size: 18),
                          ],
                        ),
                      ),
                      if (widget.onLocate != null)
                        IconButton.outlined(
                          style: _heroButtonStyle,
                          tooltip: 'Dùng vị trí hiện tại',
                          iconSize: 18,
                          onPressed: widget.locating ? null : widget.onLocate,
                          icon: const Icon(Icons.my_location_rounded),
                        ),
                      if (hasMotion)
                        IconButton.outlined(
                          style: _heroButtonStyle,
                          tooltip: _paused
                              ? 'Phát chuyển động nền'
                              : 'Tạm dừng chuyển động nền',
                          onPressed: () => setState(() => _paused = !_paused),
                          iconSize: 19,
                          icon: Icon(
                            _paused
                                ? Icons.play_arrow_rounded
                                : Icons.pause_rounded,
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: wide ? 38 : 26),
                  Wrap(
                    spacing: 20,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        WeatherFormat.temperature(current.temperature),
                        semanticsLabel: current.temperature == null
                            ? 'Chưa có nhiệt độ'
                            : 'Nhiệt độ ${current.temperature!.round()} độ C',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: wide ? 84 : 62,
                          fontWeight: FontWeight.w600,
                          letterSpacing: wide ? -5 : -3,
                          height: .98,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            WeatherCondition.label(current.code),
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: wide ? 24 : 21,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -.45,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Wrap(
                            spacing: 9,
                            runSpacing: 4,
                            children: [
                              Text(
                                'Cảm giác như ${WeatherFormat.temperature(current.apparentTemperature)}',
                                style: _observationStyle,
                              ),
                              Text(
                                'Cao ${WeatherFormat.temperature(widget.today?.max)} · Thấp ${WeatherFormat.temperature(widget.today?.min)}',
                                style: _observationStyle,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 12,
                      runSpacing: 7,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Số liệu lúc ${WeatherFormat.timestamp(current.validAt, current.timeZone)}',
                          style: _observationStyle.copyWith(fontSize: 12),
                        ),
                        const Text(
                          'Hình ảnh minh họa thời tiết, không phải camera trực tiếp.',
                          style: TextStyle(
                            color: Color(0xFFF0F5F8),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: wide ? 36 : 24),
                  _HeroMetrics(current: current, rain: widget.rain),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

const _observationStyle = TextStyle(
  color: Color(0xFFF0F5F8),
  fontSize: 13,
  fontWeight: FontWeight.w500,
  fontFeatures: [FontFeature.tabularFigures()],
);

final _heroButtonStyle = ButtonStyle(
  minimumSize: const WidgetStatePropertyAll(Size(44, 44)),
  foregroundColor: WidgetStateProperty.resolveWith(
    (states) => states.contains(WidgetState.disabled)
        ? const Color(0xFFBACAD5)
        : Colors.white,
  ),
  overlayColor: const WidgetStatePropertyAll(Color(0x22FFFFFF)),
  backgroundColor: const WidgetStatePropertyAll(Color(0x7006111A)),
  side: WidgetStateProperty.resolveWith(
    (states) => BorderSide(
      color: states.contains(WidgetState.focused)
          ? const Color(0xFFD6EDFC)
          : const Color(0x4CFFFFFF),
    ),
  ),
  shape: const WidgetStatePropertyAll(StadiumBorder()),
);

class _HeroMetrics extends StatelessWidget {
  const _HeroMetrics({required this.current, required this.rain});

  final CurrentWeather current;
  final HourlyWeather? rain;

  @override
  Widget build(BuildContext context) {
    final seconds = current.intervalSeconds;
    final rain = this.rain;
    final values = [
      (
        const FluidRainIcon(size: 21, color: _metricIcon),
        'Khả năng mưa',
        WeatherFormat.number(rain?.probability, unit: '%'),
        rain?.probability == null
            ? null
            : 'Dự báo ${WeatherFormat.clock(rain!.validAt, current.timeZone)}',
      ),
      (
        const Icon(Icons.water_drop_outlined, size: 20, color: _metricIcon),
        'Độ ẩm',
        WeatherFormat.number(current.humidity, unit: '%'),
        null,
      ),
      (
        const Icon(Icons.air_rounded, size: 21, color: _metricIcon),
        'Gió',
        WeatherFormat.number(current.windSpeed, unit: ' km/h', decimals: 1),
        null,
      ),
      (
        const Icon(Icons.water_drop_outlined, size: 20, color: _metricIcon),
        seconds == null || seconds <= 0
            ? 'Lượng mưa'
            : 'Mưa trong ${WeatherFormat.number(seconds / 60, decimals: seconds % 60 == 0 ? 0 : 1)} phút',
        WeatherFormat.number(current.precipitation, unit: ' mm', decimals: 1),
        null,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final width = constraints.maxWidth;
        final columns = width >= 640 * textScale
            ? 4
            : width >= 235 * textScale
            ? 2
            : 1;
        final rows = values.length ~/ columns;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xA30A1721),
            border: Border.all(color: const Color(0x38FFFFFF)),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              for (var row = 0; row < rows; row++)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var item = 0; item < columns; item++)
                      Expanded(
                        child: _HeroMetric(
                          metric: values[row * columns + item],
                          showDivider: item > 0,
                          showTop: row > 0,
                        ),
                      ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

const _metricIcon = Color(0xFF98D2F4);

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.metric,
    required this.showDivider,
    required this.showTop,
  });

  final (Widget, String, String, String?) metric;
  final bool showDivider;
  final bool showTop;

  @override
  Widget build(BuildContext context) {
    final (icon, label, value, hint) = metric;
    const seam = BorderSide(color: Color(0x26FFFFFF));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
      decoration: BoxDecoration(
        border: Border(
          left: showDivider ? seam : BorderSide.none,
          top: showTop ? seam : BorderSide.none,
        ),
      ),
      child: Row(
        children: [
          ExcludeSemantics(child: icon),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: _observationStyle.copyWith(fontSize: 11)),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 7,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      value,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: value.startsWith('Chưa') ? 13 : 18,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (hint != null)
                      Text(
                        hint,
                        style: _observationStyle.copyWith(fontSize: 10),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
