import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flood_ai/core/config/app_config.dart';
import 'package:flood_ai/core/network/api_client.dart';
import 'package:flood_ai/features/areas/models/area.dart';
import 'package:flood_ai/features/weather/models/weather.dart';
import 'package:flood_ai/features/weather/repositories/weather_repository.dart';
import 'package:flood_ai/features/weather/view_models/weather_view_model.dart';
import 'package:flood_ai/features/community/models/community.dart';
import 'package:flood_ai/features/community/repositories/community_repository.dart';
import 'package:flood_ai/features/community/view_models/post_composer_view_model.dart';
import 'support/fixtures.dart';

void main() {
  test('latest selected area wins when old request finishes later', () async {
    final old = Completer<http.Response>();
    final api = ApiClient(
      AppConfig('http://localhost:5289'),
      transport: MockClient((r) async {
        final id = int.parse(r.url.queryParameters['areaId']!);
        if (id == 1 && r.url.path.endsWith('current')) return old.future;
        return jsonReply(
          jsonEncode(
            r.url.path.endsWith('current') ? weatherJson(id) : forecastJson(id),
          ),
          200,
        );
      }),
    );
    final vm = WeatherViewModel(WeatherRepository(api));
    final first = vm.select(Area.fromJson(areaJson(1)));
    await vm.select(Area.fromJson(areaJson(2)));
    expect(vm.current!.areaId, 2);
    old.complete(jsonReply(jsonEncode(weatherJson(1)), 200));
    await first;
    expect(vm.area!.id, 2);
    expect(vm.current!.areaId, 2);
    expect(vm.current!.temperature, isNull);
    vm.dispose();
    api.close();
  });
  test('unknown weather never implies sunshine or rain', () {
    expect(weatherScene(null, true), WeatherScene.neutral);
    expect(weatherScene(0, null), WeatherScene.neutral);
    expect(weatherScene(999, true), WeatherScene.neutral);
    expect(weatherScene(61, true), WeatherScene.drizzle);
    expect(weatherScene(0, false), WeatherScene.night);
  });
  test(
    'partial upload retry keeps postId and never recreates the post',
    () async {
      var creates = 0, uploads = 0;
      final api = ApiClient(
        AppConfig('http://localhost:5289'),
        transport: MockClient((r) async {
          if (r.url.path.endsWith('/posts')) {
            creates++;
            return jsonReply(jsonEncode(postJson), 201);
          }
          uploads++;
          if (uploads == 1) return jsonReply('{}', 400);
          expect(r.url.path, '/api/v1/posts/23/media');
          expect(r.headers['content-type'], contains('multipart/form-data'));
          expect(latin1.decode(r.bodyBytes), contains('name="file"'));
          return jsonReply(
            '{"id":9,"mediaType":"image/png","sortOrder":0}',
            201,
          );
        }),
      )..token = 'example';
      final vm = PostComposerViewModel(CommunityRepository(api));
      final input = PostInput(
        areaId: 1,
        title: 'Ghi nhận',
        content: 'Nội dung',
        type: PostType.floodReport,
        observedAt: DateTime.utc(2026, 11, 27, 10),
      );
      final images = [
        UploadImage('image.png', Uint8List.fromList([137, 80, 78, 71])),
      ];
      await vm.submit(input, images);
      expect(vm.createdPost!.id, 23);
      expect(vm.pendingImages.length, 1);
      expect(vm.error, isNotNull);
      await vm.submit(input, images);
      expect(creates, 1);
      expect(uploads, 2);
      expect(vm.complete, true);
      vm.dispose();
      api.close();
    },
  );
}
