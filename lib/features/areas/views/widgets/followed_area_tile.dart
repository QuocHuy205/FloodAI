import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/mobile_theme.dart';
import '../../../../shared/widgets/fluid_controls.dart';
import '../../../../shared/widgets/mobile_sheet.dart';
import '../../../weather/models/weather.dart';
import '../../../weather/presentation/mobile_weather_atmosphere.dart';
import '../../../weather/presentation/weather_condition.dart';
import '../../../weather/presentation/weather_format.dart';
import '../../../weather/presentation/weather_media.dart';
import '../../../weather/presentation/weather_period.dart';
import '../../../weather/views/widgets/fluid_weather_icon.dart';
import '../../view_models/followed_areas_view_model.dart';

class FollowedAreaTile extends StatelessWidget {
  const FollowedAreaTile({
    super.key,
    required this.row,
    required this.onOpen,
    required this.onRemove,
    required this.onRetry,
    required this.mutating,
    this.current = false,
    this.onWeather,
  });
  final FollowedAreaRow row;
  final VoidCallback onOpen, onRemove, onRetry;
  final VoidCallback? onWeather;
  final bool mutating;
  final bool current;

  Future<void> _actions(BuildContext context, String metadata) async {
    final action = await showMobileSheet<VoidCallback>(
      context,
      builder: (context) => MobileSheetContent(
        title: Text(row.follow.area.name),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(metadata, style: MobileSpec.metadata),
            const SizedBox(height: 10),
            for (final (icon, label, callback, destructive) in [
              (
                Icons.visibility_outlined,
                'Xem chi tiết khu vực',
                onOpen,
                false,
              ),
              if (onWeather case final open?)
                (Icons.wb_sunny_outlined, 'Mở dự báo thời tiết', open, false),
              (Icons.bookmark_remove_outlined, 'Bỏ theo dõi', onRemove, true),
            ]) ...[
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(icon, size: 21),
                title: Text(label),
                textColor: destructive ? MobileColors.error : MobileSpec.ink,
                iconColor: destructive ? MobileColors.error : MobileSpec.muted,
                onTap: () => Navigator.of(context).pop(callback),
              ),
            ],
          ],
        ),
      ),
    );
    if (context.mounted) action?.call();
  }

  Widget _mobileTile(BuildContext context) {
    final area = row.follow.area;
    final data = row.weather;
    final scene = weatherScene(
      data?.code,
      data?.isDay,
      validAt: data?.validAt,
      timeZone: data?.timeZone,
    );
    final poster = WeatherMedia.forMobileAreaPoster(
      mobileWeatherScene(scene, data?.code),
      weatherPeriod(
        validAt: data?.validAt,
        timeZone: data?.timeZone,
        isDay: data?.isDay,
      ),
    );
    final theme = Theme.of(context).textTheme;
    final metadata = [
      if (data != null) WeatherCondition.label(data.code),
      if (data != null) WeatherFormat.clock(data.validAt, data.timeZone),
      if (data?.isStale == true) 'Dữ liệu cũ',
      if (data == null)
        row.loading ? 'Đang tải thời tiết…' : 'Chưa có dữ liệu thời tiết',
    ].join(' · ');
    const radius = BorderRadius.all(Radius.circular(MobileSpec.tileRadius));
    return ClipRRect(
      borderRadius: radius,
      child: Stack(
        children: [
          Positioned.fill(
            child: ColoredBox(
              color: const Color(0xFF253745),
              child: Image.asset(
                poster,
                fit: BoxFit.cover,
                alignment: const Alignment(0, -.62),
                cacheWidth: 620,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xDE10232F),
                    Color(0x6010232F),
                    Color(0x9C10232F),
                  ],
                  stops: [0, .68, 1],
                ),
              ),
            ),
          ),
          Material(
            color: Colors.transparent,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: InkWell(
                    key: ValueKey('followed-area-${area.id}'),
                    onTap: onOpen,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 18, 0, 18),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 7,
                                  runSpacing: 3,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      area.name,
                                      style: theme.titleMedium?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if (current)
                                      DecoratedBox(
                                        decoration: const ShapeDecoration(
                                          color: Color(0x4DFFFFFF),
                                          shape: StadiumBorder(),
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 3,
                                          ),
                                          child: Text(
                                            'Đang xem',
                                            style: theme.labelSmall?.copyWith(
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  metadata,
                                  style: theme.bodySmall?.copyWith(
                                    color: const Color(0xFFEDF4F8),
                                  ),
                                ),
                                if (row.error != null)
                                  TextButton(
                                    onPressed: row.loading ? null : onRetry,
                                    style: TextButton.styleFrom(
                                      foregroundColor: Colors.white,
                                    ),
                                    child: const Text('Thử lại thời tiết'),
                                  ),
                              ],
                            ),
                          ),
                          if (data?.temperature != null)
                            Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: Text(
                                WeatherFormat.temperature(data!.temperature),
                                style: theme.headlineLarge?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: IconButton(
                    onPressed: mutating
                        ? null
                        : () => _actions(context, metadata),
                    tooltip: 'Tùy chọn cho ${area.name}',
                    icon: const Icon(
                      Icons.more_horiz_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isFloodMobile) return _mobileTile(context);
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
                      child: kIsWeb
                          ? Center(
                              child: FluidWeatherIcon(
                                code: weather?.code,
                                isDay: weather?.isDay,
                                color: AppColors.primary,
                                size: 24,
                              ),
                            )
                          : Icon(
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
                    Icon(
                      kIsWeb
                          ? Icons.chevron_right_rounded
                          : AppIcons.chevronRight,
                      size: 20,
                      color: AppColors.secondaryText,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: kIsWeb ? const EdgeInsets.only(right: 8) : EdgeInsets.zero,
            child: PopupMenuButton<String>(
              enabled: !mutating,
              tooltip: 'Tùy chọn cho ${row.follow.area.name}',
              icon: Icon(kIsWeb ? Icons.more_vert_rounded : AppIcons.moreVert),
              iconColor: kIsWeb ? null : AppColors.secondaryText,
              style: kIsWeb ? fluidIconActionStyle(context) : null,
              position: kIsWeb ? PopupMenuPosition.under : null,
              onSelected: (_) => onRemove(),
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'remove',
                  child: kIsWeb
                      ? Row(
                          children: [
                            Icon(
                              Icons.bookmark_remove_outlined,
                              size: 20,
                              color: AppColors.error,
                            ),
                            SizedBox(width: 9),
                            Text(
                              'Bỏ theo dõi',
                              style: TextStyle(color: AppColors.error),
                            ),
                          ],
                        )
                      : Text(
                          'Bỏ theo dõi',
                          style: TextStyle(color: AppColors.error),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
