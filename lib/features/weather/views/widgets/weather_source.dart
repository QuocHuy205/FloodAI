import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../models/weather.dart';
import '../../presentation/weather_format.dart';

class WeatherSource extends StatelessWidget {
  const WeatherSource({
    super.key,
    required this.current,
    required this.forecast,
  });
  final CurrentWeather? current;
  final WeatherForecast? forecast;
  @override
  Widget build(BuildContext context) => AppSurface(
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Nguồn dữ liệu thời tiết', style: AppTypography.label),
        const SizedBox(height: 8),
        if (current?.isStale == true || forecast?.isStale == true)
          const Text(
            'Nguồn đang trả dữ liệu cũ; xem thời gian lấy dữ liệu bên dưới.',
          ),
        if (current != null) ...[
          Text('Hiện tại: ${current!.source}', style: AppTypography.secondary),
          Text(
            'Lấy dữ liệu hiện tại: ${WeatherFormat.timestamp(current!.fetchedAt, current!.timeZone)}',
            style: AppTypography.secondary,
          ),
          SelectableText(
            current!.sourceUrl,
            style: AppTypography.secondary.copyWith(color: AppColors.primary),
          ),
        ],
        if (forecast != null) ...[
          const SizedBox(height: 8),
          Text('Dự báo: ${forecast!.source}', style: AppTypography.secondary),
          if (forecast!.sourceUrl != current?.sourceUrl)
            SelectableText(
              forecast!.sourceUrl,
              style: AppTypography.secondary.copyWith(color: AppColors.primary),
            ),
          Text(
            'Cập nhật dự báo: ${WeatherFormat.timestamp(forecast!.fetchedAt, forecast!.timeZone)}',
            style: AppTypography.secondary,
          ),
        ],
        const SizedBox(height: 8),
        Text(
          'Múi giờ: ${current?.timeZone ?? forecast?.timeZone ?? 'Chưa có dữ liệu'}',
          style: AppTypography.secondary.copyWith(
            color: AppColors.secondaryText,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Ảnh bầu trời do AI tạo chỉ minh họa điều kiện thời tiết, không phải camera tại khu vực. Số liệu lấy từ API; dữ liệu thiếu không thay bằng 0.',
          style: AppTypography.secondary,
        ),
      ],
    ),
  );
}
