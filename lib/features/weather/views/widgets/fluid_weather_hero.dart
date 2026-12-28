import 'package:flutter/material.dart';
import '../../../../core/theme/fluid_web_theme.dart';
import '../../models/weather.dart';
import '../../presentation/weather_condition.dart';
import '../../presentation/weather_format.dart';

class FluidWeatherHero extends StatelessWidget {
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
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final large =
          box.maxWidth >= 780 &&
          MediaQuery.textScalerOf(context).scale(16) < 22;
      final time = WeatherFormat.local(current.validAt, current.timeZone);
      final date = MaterialLocalizations.of(context).formatFullDate(time);
      final c = context.sky;
      final rainAt = rain == null
          ? ''
          : WeatherFormat.clock(rain!.validAt, current.timeZone);
      final seconds = current.intervalSeconds;
      Widget metric(
        IconData icon,
        String label,
        double? value,
        String unit, {
        int precision = 0,
        String? tip,
      }) {
        final text = value == null
            ? '—'
            : WeatherFormat.number(value, decimals: precision);
        return Tooltip(
          message: tip ?? label,
          child: Container(
            constraints: BoxConstraints(minHeight: large ? 116 : 92),
            padding: EdgeInsets.all(large ? 19 : 13),
            decoration: BoxDecoration(
              border: Border.all(color: context.line),
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.alphaBlend(
                    context.mist,
                    c.surface.withValues(alpha: .32),
                  ),
                  c.surface.withValues(alpha: .65),
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(icon, color: c.primary, size: 18),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        label,
                        style: TextStyle(fontSize: 13, color: c.onSurface),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text.rich(
                    TextSpan(
                      text: text,
                      children: [
                        if (value != null)
                          TextSpan(
                            text: '  $unit',
                            style: const TextStyle(
                              fontSize: 14,
                              letterSpacing: 0,
                            ),
                          ),
                      ],
                    ),
                    style: TextStyle(
                      fontWeight: FontWeight.w400,
                      fontSize: large ? 31 : 25,
                      letterSpacing: -.8,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      final metrics = LayoutBuilder(
        builder: (_, b) {
          final items = [
            metric(Icons.water_drop_outlined, 'Độ ẩm', current.humidity, '%'),
            metric(
              Icons.beach_access_outlined,
              'Khả năng mưa',
              rain?.probability,
              '%',
              tip: rainAt.isEmpty ? 'Chưa có dự báo' : 'Dự báo lúc $rainAt',
            ),
            metric(
              Icons.air_rounded,
              'Tốc độ gió',
              current.windSpeed,
              'km/h',
              precision: 1,
            ),
            metric(
              Icons.grain_rounded,
              'Giáng thủy',
              current.precipitation,
              'mm',
              precision: 1,
              tip: seconds == null
                  ? 'Giáng thủy'
                  : 'Trong ${seconds ~/ 60} phút',
            ),
          ];
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final item in items)
                SizedBox(
                  width: b.maxWidth < 264 ? b.maxWidth : (b.maxWidth - 12) / 2,
                  child: item,
                ),
            ],
          );
        },
      );
      final data = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              Semantics(
                header: true,
                child: Text(
                  areaName,
                  style: TextStyle(
                    fontSize: large ? 46 : 34,
                    letterSpacing: -1.1,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (box.maxWidth < 375)
                IconButton.outlined(
                  key: const ValueKey('fluid-weather-area'),
                  onPressed: onSelect,
                  tooltip: 'Đổi khu vực',
                  icon: const Icon(Icons.location_on_outlined, size: 18),
                )
              else
                OutlinedButton.icon(
                  key: const ValueKey('fluid-weather-area'),
                  onPressed: onSelect,
                  icon: const Icon(Icons.location_on_outlined, size: 17),
                  label: const Text('Đổi khu vực'),
                ),
              if (onLocate != null)
                IconButton.outlined(
                  onPressed: locating ? null : onLocate,
                  tooltip: 'Dùng vị trí hiện tại',
                  icon: const Icon(Icons.my_location_rounded, size: 18),
                ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            '$date · ${WeatherFormat.clock(current.validAt, current.timeZone)}',
            style: const TextStyle(fontSize: 14),
          ),
          SizedBox(height: large ? 34 : 18),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  current.temperature == null
                      ? '—'
                      : WeatherFormat.number(current.temperature),
                  style: TextStyle(
                    fontSize: large ? 146 : 104,
                    height: 1,
                    letterSpacing: -4,
                    fontVariations: const [FontVariation.weight(200)],
                    fontWeight: FontWeight.w200,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(top: large ? 18 : 10, left: 6),
                  child: Text(
                    '°C',
                    style: TextStyle(
                      fontSize: large ? 49 : 35,
                      fontVariations: const [FontVariation.weight(260)],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            WeatherCondition.label(current.code),
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 25,
              letterSpacing: -.6,
            ),
          ),
          const SizedBox(height: 11),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              if (current.apparentTemperature != null)
                Text(
                  'Cảm giác ${WeatherFormat.temperature(current.apparentTemperature)}',
                ),
              if (today?.max != null)
                Text('Cao ${WeatherFormat.temperature(today?.max)}'),
              if (today?.min != null)
                Text('Thấp ${WeatherFormat.temperature(today?.min)}'),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(
                'Cập nhật ${WeatherFormat.timestamp(current.fetchedAt, current.timeZone)}',
                style: const TextStyle(fontSize: 13),
              ),
              ValueListenableBuilder(
                valueListenable: webMotion,
                builder: (context, enabled, _) => IconButton(
                  tooltip: enabled ? 'Tạm dừng chuyển động' : 'Bật chuyển động',
                  onPressed: () => webMotion.value = !enabled,
                  icon: Icon(
                    enabled
                        ? Icons.pause_circle_outline
                        : Icons.play_circle_outline,
                    size: 19,
                  ),
                ),
              ),
            ],
          ),
        ],
      );
      return Padding(
        padding: EdgeInsets.only(top: large ? 26 : 0, bottom: large ? 22 : 2),
        child: large
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(flex: 57, child: data),
                  const SizedBox(width: 28),
                  Expanded(flex: 43, child: metrics),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [data, const SizedBox(height: 18), metrics],
              ),
      );
    },
  );
}
