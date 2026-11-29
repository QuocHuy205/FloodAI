import '../../../../core/theme/app_icons.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../models/weather.dart';
import '../../presentation/weather_condition.dart';
import '../../presentation/weather_format.dart';

class DailyForecastSection extends StatelessWidget {
  const DailyForecastSection({
    super.key,
    required this.days,
    required this.timeZone,
  });
  final List<DailyWeather> days;
  final String timeZone;
  @override
  Widget build(BuildContext context) => AppSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Dự báo 7 ngày', style: AppTypography.heading),
            const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  AppIcons.calendarTodayOutlined,
                  size: 14,
                  color: AppColors.primary,
                ),
                SizedBox(width: 4),
                Text(
                  'Dự báo',
                  style: TextStyle(fontSize: 14, color: AppColors.primary),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (days.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('Chưa có dữ liệu dự báo ngày.'),
          ),
        for (var i = 0; i < days.length; i++) ...[
          if (i != 0) const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final day = days[i];
                final large =
                    MediaQuery.textScalerOf(context).scale(14) > 19 ||
                    constraints.maxWidth < 280;
                final label = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      WeatherFormat.day(day.date, DateTime.now(), timeZone),
                      style: AppTypography.body,
                    ),
                    Text(
                      '${day.date.substring(8, 10)}/${day.date.substring(5, 7)}',
                      style: AppTypography.secondary.copyWith(
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                );
                final rain = Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Tooltip(
                      message: WeatherCondition.label(day.code),
                      child: Icon(
                        WeatherCondition.icon(day.code, isDay: true),
                        size: 20,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      day.probability == null
                          ? '—'
                          : WeatherFormat.number(day.probability, unit: '%'),
                      style: AppTypography.secondary.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                );
                final temps = Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      'Thấp ${WeatherFormat.temperature(day.min)}',
                      style: AppTypography.secondary.copyWith(
                        color: AppColors.secondaryText,
                      ),
                    ),
                    Text(
                      'Cao ${WeatherFormat.temperature(day.max)}',
                      style: AppTypography.label,
                    ),
                  ],
                );
                return Semantics(
                  label:
                      '${WeatherCondition.label(day.code)}. ${day.min == null || day.max == null || day.probability == null ? 'Có dữ liệu chưa được cung cấp.' : ''}',
                  child: large
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: label),
                                rain,
                              ],
                            ),
                            const SizedBox(height: 8),
                            temps,
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(child: label),
                            rain,
                            const SizedBox(width: 12),
                            Flexible(
                              flex: 2,
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: temps,
                              ),
                            ),
                          ],
                        ),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 4),
        Text(
          '—: chưa có dữ liệu. Tỷ lệ % là khả năng mưa dự báo.',
          style: AppTypography.secondary.copyWith(
            color: AppColors.secondaryText,
          ),
        ),
      ],
    ),
  );
}
