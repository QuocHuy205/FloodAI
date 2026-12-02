import '../../../../core/theme/app_icons.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../models/weather.dart';
import '../../presentation/weather_condition.dart';
import '../../presentation/weather_format.dart';

class CurrentWeatherSection extends StatelessWidget {
  const CurrentWeatherSection({
    super.key,
    required this.current,
    required this.today,
    required this.rainHour,
  });
  final CurrentWeather current;
  final DailyWeather? today;
  final HourlyWeather? rainHour;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  label: current.temperature == null
                      ? 'Nhiệt độ: chưa có dữ liệu'
                      : 'Nhiệt độ ${WeatherFormat.number(current.temperature)} độ C',
                  child: ExcludeSemantics(
                    child: Text(
                      WeatherFormat.temperature(current.temperature),
                      key: const ValueKey('current-temperature'),
                      style: AppTypography.weatherTemperature.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  WeatherCondition.label(current.code),
                  style: AppTypography.heading.copyWith(color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Icon(
            WeatherCondition.icon(current.code, isDay: current.isDay),
            size: 56,
          ),
        ],
      ),
      const SizedBox(height: 8),
      Text(
        current.apparentTemperature == null
            ? 'Cảm giác như: chưa có dữ liệu'
            : 'Cảm giác như ${WeatherFormat.temperature(current.apparentTemperature)}',
        style: AppTypography.body.copyWith(color: Colors.white),
      ),
      const SizedBox(height: 4),
      Text(
        'Cao nhất ${WeatherFormat.temperature(today?.max)} · Thấp nhất ${WeatherFormat.temperature(today?.min)}',
        style: AppTypography.secondary.copyWith(color: Colors.white),
      ),
      const SizedBox(height: 4),
      Text(
        'Dữ liệu lúc ${WeatherFormat.timestamp(current.validAt, current.timeZone)}',
        style: AppTypography.secondary.copyWith(color: Colors.white),
      ),
      const SizedBox(height: 4),
      Text(
        'Cập nhật lúc ${WeatherFormat.clock(current.fetchedAt, current.timeZone)}',
        style: AppTypography.secondary.copyWith(color: Colors.white),
      ),
      const SizedBox(height: 16),
      LayoutBuilder(
        builder: (context, constraints) {
          final columns =
              MediaQuery.textScalerOf(context).scale(16) > 24 ||
                  constraints.maxWidth < 280
              ? 1
              : kIsWeb && constraints.maxWidth >= 720
              ? 4
              : 2;
          final width = (constraints.maxWidth - (columns - 1) * 8) / columns;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              MetricTile(
                width: width,
                label: 'Khả năng mưa',
                value: WeatherFormat.number(rainHour?.probability, unit: '%'),
                icon: AppIcons.umbrellaOutlined,
              ),
              MetricTile(
                width: width,
                label: 'Độ ẩm',
                value: WeatherFormat.number(current.humidity, unit: '%'),
                icon: AppIcons.waterDropOutlined,
              ),
              MetricTile(
                width: width,
                label: 'Gió',
                value: WeatherFormat.number(
                  current.windSpeed,
                  unit: ' km/h',
                  decimals: 1,
                ),
                icon: AppIcons.air,
              ),
              MetricTile(
                width: width,
                label: current.intervalSeconds == null
                    ? 'Lượng mưa'
                    : 'Mưa trong ${WeatherFormat.number(current.intervalSeconds! / 60)} phút',
                value: WeatherFormat.number(
                  current.precipitation,
                  unit: ' mm',
                  decimals: 1,
                ),
                icon: AppIcons.waterDrop,
              ),
            ],
          );
        },
      ),
      if (rainHour != null) ...[
        const SizedBox(height: 8),
        Text(
          'Khả năng mưa theo dự báo lúc ${WeatherFormat.clock(rainHour!.validAt, current.timeZone)}.',
          style: AppTypography.secondary.copyWith(color: Colors.white),
        ),
      ],
    ],
  );
}

class MetricTile extends StatelessWidget {
  const MetricTile({
    super.key,
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
  });
  final double width;
  final String label, value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: AppSurface(
      translucent: true,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 16),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.secondary.copyWith(color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(value, style: AppTypography.title.copyWith(color: Colors.white)),
        ],
      ),
    ),
  );
}
