import 'package:flutter_test/flutter_test.dart';
import 'package:flood_ai/features/flow/repositories/flow_repository.dart';
import 'package:flood_ai/core/config/app_config.dart';
import 'package:flood_ai/core/network/api_client.dart';
import 'package:flood_ai/core/network/api_exception.dart';
import 'package:flood_ai/features/areas/repositories/areas_repository.dart';
import 'package:flood_ai/features/community/repositories/community_repository.dart';
import 'package:flood_ai/features/community/models/community.dart';
import 'package:flood_ai/features/weather/repositories/weather_repository.dart';

void main() {
  const enabled = bool.fromEnvironment('RUN_LIVE_API');
  const dataEnabled = bool.fromEnvironment('RUN_LIVE_DATA');
  late ApiClient api;
  setUp(
    () => api = ApiClient(
      AppConfig(
        const String.fromEnvironment(
          'API_BASE_URL',
          defaultValue: 'http://localhost:5289',
        ),
      ),
    ),
  );
  tearDown(() => api.close());

  test(
    'live: health is reachable through the actual Dart HTTP client',
    () async {
      expect(await api.health(), true);
    },
    skip: !enabled,
  );

  test('live: backend rejects anonymous access to profile', () async {
    await expectLater(
      api.request('GET', 'me'),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)),
    );
  }, skip: !enabled);

  test(
    'live: area community feed and any published detail are public',
    () async {
      final areas = await AreasRepository(api).list();
      expect(areas, isNotEmpty);
      final community = CommunityRepository(api);
      final page = await community.feed(areas.first.id, pageSize: 2);
      expect(page.items.length, lessThanOrEqualTo(2));
      expect(page.items.every((post) => post.status == 'APPROVED'), true);
      for (final type in PostType.values) {
        final filtered = await community.feed(
          areas.first.id,
          pageSize: 2,
          type: type,
        );
        expect(
          filtered.items.every(
            (post) => post.status == 'APPROVED' && post.type == type.value,
          ),
          true,
        );
      }
      if (page.items.isNotEmpty) {
        final post = await community.post(page.items.first.id);
        expect(post.id, page.items.first.id);
        expect(post.status, 'APPROVED');
        final comments = await community.comments(post.id);
        expect(
          comments.items.every(
            (item) => item.postId == post.id && item.status == 'APPROVED',
          ),
          true,
        );
      }
    },
    skip: !dataEnabled,
  );

  test('live: unavailable parent has no public comments', () async {
    await expectLater(
      CommunityRepository(api).comments(9223372036854775807),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 404)),
    );
  }, skip: !enabled);

  test(
    'live: data contracts parse from local backend without mock data',
    () async {
      final areas = await AreasRepository(api).list(weatherOnly: true);
      expect(
        areas,
        isNotEmpty,
        reason: 'Cần ít nhất một khu vực có tọa độ thời tiết trong database.',
      );
      await FlowRepository(api).basins();
      final weather = WeatherRepository(api);
      expect((await weather.current(areas.first.id)).areaId, areas.first.id);
      expect((await weather.forecast(areas.first.id)).areaId, areas.first.id);
    },
    skip: !dataEnabled,
  );
}
