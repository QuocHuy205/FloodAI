import 'package:flutter_test/flutter_test.dart';
import 'package:flood_ai/core/config/app_config.dart';
import 'package:flood_ai/core/location/device_location.dart';
import 'package:flood_ai/core/network/api_client.dart';
import 'package:flood_ai/features/areas/repositories/areas_repository.dart';

void main() {
  test(
    'live: public reference point resolves to active weather area',
    () async {
      final api = ApiClient(
        AppConfig(
          const String.fromEnvironment(
            'API_BASE_URL',
            defaultValue: 'http://127.0.0.1:5291',
          ),
        ),
      );
      addTearDown(api.close);
      final result = await AreasRepository(
        api,
      ).resolveLocation(const DevicePosition(16.06778, 108.22083, 30));
      expect(result.status, 'MATCHED');
      expect(result.area!.code, 'da_nang');
      expect(result.area!.supportsWeather, true);
    },
    skip: !const bool.fromEnvironment('RUN_LIVE_LOCATION'),
  );
}
