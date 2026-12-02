import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../../core/location/device_location.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../view_models/weather_location_view_model.dart';

class WeatherLocationControls extends StatelessWidget {
  const WeatherLocationControls({
    super.key,
    required this.model,
    required this.onManual,
  });
  final WeatherLocationViewModel model;
  final VoidCallback onManual;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AppSurface(
        translucent: true,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              model.automatic
                  ? 'Địa phương theo vị trí hiện tại'
                  : 'Bạn có thể dùng vị trí để tự chọn địa phương.',
              style: const TextStyle(color: Colors.white),
            ),
            if (model.busy || model.restoring) ...[
              const SizedBox(height: 8),
              const LinearProgressIndicator(),
              Text(
                model.restoring
                    ? 'Đang khôi phục lựa chọn…'
                    : 'Đang xác định khu vực…',
                style: const TextStyle(color: Colors.white),
              ),
            ],
            if (model.message != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  model.message!,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                TextButton.icon(
                  key: const ValueKey('use-device-location'),
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  onPressed: model.busy ? null : () => model.useCurrent(),
                  icon: const Icon(AppIcons.locationOnOutlined),
                  label: Text(
                    model.automatic
                        ? 'Cập nhật vị trí'
                        : 'Dùng vị trí hiện tại',
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  onPressed: onManual,
                  child: const Text('Chọn thủ công'),
                ),
                if (!kIsWeb &&
                    (model.issue == LocationIssue.disabled ||
                        model.issue == LocationIssue.deniedForever))
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    onPressed: model.openSettings,
                    child: const Text('Mở cài đặt'),
                  ),
              ],
            ),
            if (model.source != null)
              const Text(
                'Khu vực tham chiếu theo địa giới OCHA/HDX, không phải địa chỉ chính xác.',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
          ],
        ),
      ),
    ),
  );
}
