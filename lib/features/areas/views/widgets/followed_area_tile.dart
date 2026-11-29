import 'package:flutter/material.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../weather/presentation/weather_condition.dart';
import '../../../weather/presentation/weather_format.dart';
import '../../view_models/followed_areas_view_model.dart';

class FollowedAreaTile extends StatelessWidget {
  const FollowedAreaTile({
    super.key,
    required this.row,
    required this.onOpen,
    required this.onRemove,
    required this.onRetry,
    required this.mutating,
  });
  final FollowedAreaRow row;
  final VoidCallback onOpen, onRemove, onRetry;
  final bool mutating;
  @override
  Widget build(BuildContext context) {
    final weather = row.weather;
    return Material(
      color: AppColors.surface,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: InkWell(
              key: ValueKey('followed-area-${row.follow.area.id}'),
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        WeatherCondition.icon(
                          weather?.code,
                          isDay: weather?.isDay,
                        ),
                        color: AppColors.primary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            row.follow.area.name,
                            style: AppTypography.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          if (row.loading && weather == null)
                            const Text(
                              'Đang tải thời tiết…',
                              style: AppTypography.secondary,
                            )
                          else if (weather != null) ...[
                            Text(
                              '${WeatherFormat.temperature(weather.temperature)} · ${WeatherCondition.label(weather.code)}',
                              style: AppTypography.secondary,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Số liệu lúc ${WeatherFormat.timestamp(weather.validAt, weather.timeZone)}',
                              style: AppTypography.secondary.copyWith(
                                color: AppColors.secondaryText,
                              ),
                            ),
                            Text(
                              'Cập nhật ${WeatherFormat.timestamp(weather.fetchedAt, weather.timeZone)} · ${weather.source}',
                              style: AppTypography.secondary.copyWith(
                                color: AppColors.secondaryText,
                              ),
                            ),
                          ] else
                            const Text(
                              'Chưa có dữ liệu thời tiết',
                              style: AppTypography.secondary,
                            ),
                          if (row.error != null) ...[
                            Text(
                              row.error!.statusCode == 422
                                  ? 'Khu vực chưa được cấu hình tọa độ thời tiết.'
                                  : row.error!.message,
                              style: AppTypography.secondary.copyWith(
                                color: AppColors.secondaryText,
                              ),
                            ),
                            TextButton(
                              onPressed: row.loading ? null : onRetry,
                              child: const Text('Thử lại thời tiết'),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      AppIcons.chevronRight,
                      size: 20,
                      color: AppColors.secondaryText,
                    ),
                  ],
                ),
              ),
            ),
          ),
          PopupMenuButton<String>(
            enabled: !mutating,
            tooltip: 'Tùy chọn cho ${row.follow.area.name}',
            icon: const Icon(AppIcons.moreVert, color: AppColors.secondaryText),
            onSelected: (_) => onRemove(),
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'remove',
                child: Text(
                  'Bỏ theo dõi',
                  style: TextStyle(color: AppColors.error),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
