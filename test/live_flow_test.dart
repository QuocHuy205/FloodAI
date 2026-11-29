import 'package:flutter_test/flutter_test.dart';
import 'package:flood_ai/core/config/app_config.dart';
import 'package:flood_ai/core/network/api_client.dart';
import 'package:flood_ai/features/flow/repositories/flow_repository.dart';

void main() {
  test(
    'live: GloFAS catalog and daily forecast parse real backend response',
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
      final repo = FlowRepository(api);
      final basins = await repo.basins();
      final locations = await repo.locations();
      expect(basins, isNotEmpty);
      expect(locations, isNotEmpty);
      final location = locations.firstWhere((p) => p.supported);
      final data = await repo.forecast(location.code);
      expect(data.code, location.code);
      expect(data.days.length, 8);
      expect(data.official, false);
      expect(data.unit, 'm3/s');
      expect(
        data.days.every((d) => d.discharge != null && d.discharge! >= 0),
        true,
      );
    },
    skip: !const bool.fromEnvironment('RUN_LIVE_FLOW'),
  );
}
