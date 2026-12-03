import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../models/weather.dart';
import '../../presentation/weather_format.dart';

class WeatherSource extends StatelessWidget {
  const WeatherSource({
    super.key,
    required this.current,
    required this.forecast,
    this.compact = false,
  });
  final CurrentWeather? current;
  final WeatherForecast? forecast;
  final bool compact;

  Future<void> _copyAddress(BuildContext context, String address) async {
    var message = 'Đã sao chép địa chỉ nguồn.';
    try {
      await Clipboard.setData(ClipboardData(text: address));
    } on PlatformException {
      message = 'Chưa sao chép được địa chỉ nguồn. Vui lòng thử lại.';
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _compactBody(BuildContext context) {
    const label = TextStyle(color: Colors.white, fontWeight: FontWeight.w600);
    const detail = TextStyle(
      color: Color(0xFFE6F0F6),
      fontSize: 12,
      height: 1.4,
    );
    const border = Color(0x40E6F0F6);
    final observationUrl = current?.sourceUrl.trim() ?? '';
    final forecastUrl = forecast?.sourceUrl.trim() ?? '';
    final distinctUrls =
        observationUrl.isNotEmpty &&
        forecastUrl.isNotEmpty &&
        observationUrl != forecastUrl;
    final timeZone = current?.timeZone ?? forecast?.timeZone;

    Widget copyButton(String title, String url) => TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: const Color(0xFFC1E7FF),
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      ),
      icon: const Icon(Icons.content_copy_rounded, size: 16),
      label: Text(title),
      onPressed: () => _copyAddress(context, url),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(height: 20, color: border),
          if (current case final observation?) ...[
            Text('Hiện tại · ${observation.source}', style: label),
            Text(
              'Cập nhật ${WeatherFormat.timestamp(observation.fetchedAt, observation.timeZone)}',
              style: detail,
            ),
          ],
          if (forecast case final prediction?) ...[
            if (current != null) const SizedBox(height: 12),
            Text('Dự báo · ${prediction.source}', style: label),
            Text(
              'Cập nhật ${WeatherFormat.timestamp(prediction.fetchedAt, prediction.timeZone)}',
              style: detail,
            ),
          ],
          if (timeZone != null && timeZone.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              timeZone == 'Asia/Ho_Chi_Minh'
                  ? 'Giờ Việt Nam (UTC+7)'
                  : 'Múi giờ: $timeZone',
              style: detail,
            ),
          ],
          if (distinctUrls)
            Wrap(
              spacing: 8,
              children: [
                copyButton('Sao chép địa chỉ hiện tại', observationUrl),
                copyButton('Sao chép địa chỉ dự báo', forecastUrl),
              ],
            )
          else if (observationUrl.isNotEmpty || forecastUrl.isNotEmpty)
            copyButton(
              'Sao chép địa chỉ nguồn',
              observationUrl.isNotEmpty ? observationUrl : forecastUrl,
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (compact) return _compactBody(context);
    return AppSurface(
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
            Text(
              'Hiện tại: ${current!.source}',
              style: AppTypography.secondary,
            ),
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
                style: AppTypography.secondary.copyWith(
                  color: AppColors.primary,
                ),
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
            'Số liệu lấy từ API; dữ liệu thiếu không thay bằng 0.',
            style: AppTypography.secondary,
          ),
        ],
      ),
    );
  }
}
