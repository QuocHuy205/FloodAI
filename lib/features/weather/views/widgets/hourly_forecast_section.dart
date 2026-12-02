import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../../../shared/widgets/horizontal_scroll.dart';
import '../../models/weather.dart';
import '../../presentation/weather_condition.dart';
import '../../presentation/weather_format.dart';

class HourlyForecastSection extends StatelessWidget {
  const HourlyForecastSection({
    super.key,
    required this.hours,
    required this.timeZone,
  });
  final List<HourlyWeather> hours;
  final String timeZone;
  @override
  Widget build(BuildContext context) {
    final visible = hours.take(24).toList(growable: false);
    final ruler = TextPainter(
      text: TextSpan(
        text: '23:00',
        style: AppTypography.label.copyWith(
          fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
        ),
      ),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
    )..layout();
    final width = (ruler.width + 28).clamp(80.0, double.infinity).toDouble();
    ruler.dispose();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: [
            Text(
              'Dự báo theo giờ',
              style: AppTypography.heading.copyWith(color: Colors.white),
            ),
            Text(
              '24 giờ tới',
              style: AppTypography.label.copyWith(color: Colors.white),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (visible.isEmpty)
          Text(
            'Chưa có dữ liệu dự báo cho các giờ tiếp theo.',
            style: AppTypography.secondary.copyWith(color: Colors.white),
          )
        else
          AppHorizontalScroll(
            scrollKey: const ValueKey('hourly-list'),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var index = 0; index < visible.length; index++) ...[
                    if (index != 0) const SizedBox(width: 8),
                    SizedBox(
                      width: width,
                      child: AppSurface(
                        translucent: true,
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              WeatherFormat.clock(
                                visible[index].validAt,
                                timeZone,
                              ),
                              style: AppTypography.label.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${WeatherFormat.local(visible[index].validAt, timeZone).day}/${WeatherFormat.local(visible[index].validAt, timeZone).month}',
                              style: AppTypography.secondary.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Tooltip(
                              message: WeatherCondition.label(
                                visible[index].code,
                              ),
                              child: Icon(
                                WeatherCondition.icon(visible[index].code),
                                size: 24,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              WeatherFormat.temperature(
                                visible[index].temperature,
                              ),
                              style: AppTypography.title.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Semantics(
                              label:
                                  'Khả năng mưa ${WeatherFormat.number(visible[index].probability, unit: '%')}',
                              child: Text(
                                visible[index].probability == null
                                    ? '—'
                                    : WeatherFormat.number(
                                        visible[index].probability,
                                        unit: '%',
                                      ),
                                style: AppTypography.secondary.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
