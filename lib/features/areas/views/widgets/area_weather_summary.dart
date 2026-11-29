import 'package:flutter/material.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/data_state.dart';
import '../../../weather/models/weather.dart';
import '../../../weather/presentation/weather_condition.dart';
import '../../../weather/presentation/weather_format.dart';
import '../../../weather/presentation/weather_period.dart';
import '../../../weather/views/widgets/weather_background.dart';
import '../../view_models/area_overview_view_model.dart';

class AreaWeatherSummary extends StatelessWidget {
  const AreaWeatherSummary({
    super.key,
    required this.state,
    required this.onRetry,
    required this.onOpen,
  });
  final OverviewSection<CurrentWeather> state;
  final VoidCallback onRetry, onOpen;
  @override
  Widget build(BuildContext context) {
    final data = state.data;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: WeatherBackground(
        period: weatherPeriod(
          validAt: data?.validAt,
          timeZone: data?.timeZone,
          isDay: data?.isDay,
        ),
        scene: weatherScene(
          data?.code,
          data?.isDay,
          validAt: data?.validAt,
          timeZone: data?.timeZone,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (state.loading) ...[
                const LinearProgressIndicator(
                  color: Colors.white,
                  minHeight: 2,
                ),
                const SizedBox(height: 12),
              ],
              if (data != null) ...[
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            WeatherFormat.temperature(data.temperature),
                            key: const ValueKey('overview-temperature'),
                            style: AppTypography.weatherTemperature.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            WeatherCondition.label(data.code),
                            style: AppTypography.body.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      WeatherCondition.icon(data.code, isDay: data.isDay),
                      size: 48,
                    ),
                  ],
                ),
                Text(
                  'Số liệu lúc ${WeatherFormat.timestamp(data.validAt, data.timeZone)}',
                  style: AppTypography.secondary.copyWith(color: Colors.white),
                ),
                Text(
                  'Cập nhật ${WeatherFormat.timestamp(data.fetchedAt, data.timeZone)} · ${data.source}',
                  style: AppTypography.secondary.copyWith(color: Colors.white),
                ),
              ] else if (state.loading)
                const Text(
                  'Đang tải thời tiết…',
                  style: TextStyle(color: Colors.white),
                ),
              if (state.error != null) ...[
                const SizedBox(height: 8),
                InlineNotice(
                  onPhoto: true,
                  message: state.error!.statusCode == 422
                      ? 'Khu vực chưa được cấu hình tọa độ thời tiết.'
                      : '${data == null ? 'Chưa tải được thời tiết.' : 'Chưa cập nhật được thời tiết; đang hiển thị số liệu trước đó.'} ${state.error!.message}',
                  action: state.loading ? null : onRetry,
                ),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onOpen,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.black.withValues(alpha: .15),
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: .35),
                    ),
                  ),
                  icon: const Icon(AppIcons.partlyCloudy),
                  label: const Text('Xem dự báo thời tiết'),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Ảnh nền minh họa thời tiết',
                style: AppTypography.secondary.copyWith(color: Colors.white70),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
