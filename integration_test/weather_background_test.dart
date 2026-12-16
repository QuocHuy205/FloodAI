import 'package:flood_ai/features/weather/repositories/weather_selection_store.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';
import 'package:video_player/video_player.dart';
import 'package:flood_ai/features/weather/presentation/mobile_weather_atmosphere.dart';
import 'package:flood_ai/features/weather/presentation/weather_media.dart';
import 'package:flood_ai/features/weather/presentation/weather_period.dart';
import 'package:flood_ai/app/app.dart';
import 'package:flood_ai/app/app_dependencies.dart';
import 'package:flood_ai/core/config/app_config.dart';
import 'package:flood_ai/core/network/api_client.dart';
import 'package:flood_ai/core/theme/app_theme.dart';
import 'package:flood_ai/features/areas/models/area.dart';
import 'package:flood_ai/features/areas/repositories/areas_repository.dart';
import 'package:flood_ai/features/weather/models/weather.dart';
import 'package:flood_ai/features/weather/repositories/weather_repository.dart';
import 'package:flood_ai/features/weather/view_models/weather_view_model.dart';
import 'package:flood_ai/features/weather/views/weather_view.dart';
import 'package:flood_ai/features/weather/views/widgets/weather_background.dart';
import 'package:flood_ai/shared/widgets/app_bottom_navigation.dart';
import '../test/support/fixtures.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final names = <String>[];
  Future<void> waitFor(WidgetTester tester, bool Function() ready) async {
    final end = DateTime.now().add(const Duration(seconds: 18));
    while (!ready() && DateTime.now().isBefore(end)) {
      await Future<void>.delayed(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 120));
    }
    expect(ready(), true);
  }

  Future<void> capture(WidgetTester tester, String name) async {
    await tester.pump(const Duration(milliseconds: 500));
    await Future<void>.delayed(const Duration(milliseconds: 250));
    await tester.pump();
    final bytes = await binding.takeScreenshot(name);
    final folder = Directory(
      '${Directory.systemTemp.path}/floodai-weather-background',
    );
    await folder.create(recursive: true);
    await File('${folder.path}/$name.png').writeAsBytes(bytes);
    names.add(name);
    binding.reportData?.remove('screenshots');
    binding.reportData?['screenshotDirectory'] = folder.path;
    binding.reportData?['screenshotNames'] = names;
  }

  testWidgets(
    'real backend picker and mobile weather lifecycle',
    (tester) async {
      tester.testTextInput.register();
      addTearDown(tester.testTextInput.unregister);
      final live = AppDependencies(
        ApiClient(AppConfig.fromEnvironment()),
        locationStore: MemoryWeatherSelectionStore(),
        store: MemoryTokenStore(),
      );
      await live.session.restore();
      final areas = await live.areas.list(weatherOnly: true);
      expect(areas.any((a) => a.code == 'da_nang'), true);
      await tester.pumpWidget(FloodAiApp(dependencies: live));
      await binding.convertFlutterSurfaceToImage();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.tap(find.text('Chọn khu vực xem thời tiết'));
      await tester.pump(const Duration(milliseconds: 700));
      await waitFor(
        tester,
        () => find.byKey(const ValueKey('area-search')).evaluate().isNotEmpty,
      );
      await tester.enterText(
        find.byKey(const ValueKey('area-search')),
        'Da Nang',
      );
      await waitFor(
        tester,
        () => find
            .byKey(
              ValueKey(
                'area-result-${areas.firstWhere((a) => a.code == 'da_nang').id}',
              ),
            )
            .evaluate()
            .isNotEmpty,
      );
      await tester.tap(
        find.byKey(
          ValueKey(
            'area-result-${areas.firstWhere((a) => a.code == 'da_nang').id}',
          ),
        ),
      );
      await waitFor(
        tester,
        () => find
            .byKey(const ValueKey('current-temperature'))
            .evaluate()
            .isNotEmpty,
      );
      final scene = tester
          .widget<WeatherBackground>(find.byType(WeatherBackground).first)
          .scene;
      final effect = find.byType(MobileWeatherAtmosphere);
      final mobileMotion = MobileWeatherAtmosphere.supports(scene);
      expect(effect, mobileMotion ? findsOneWidget : findsNothing);
      await capture(tester, 'weather-background-live-danang');
      await tester.tap(find.text('Cá nhân').last);
      await tester.pump(const Duration(milliseconds: 700));
      expect(effect, findsNothing);
      expect(find.byType(VideoPlayer), findsNothing);
      await tester.tap(find.text('Thời tiết').last);
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.byKey(const ValueKey('current-temperature')), findsOneWidget);
      expect(effect, mobileMotion ? findsOneWidget : findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 300));
      live.dispose();
    },
    skip: !const bool.fromEnvironment('LIVE_WEATHER'),
  );

  testWidgets(
    'Android weather scenes use native video and retain one overlay',
    (tester) async {
      await binding.convertFlutterSurfaceToImage();
      final cases = <({String name, int code, bool day, int hour})>[
        (name: 'sunny-dawn', code: 0, day: true, hour: 6),
        (name: 'sunny-morning', code: 0, day: true, hour: 9),
        (name: 'sunny-day', code: 0, day: true, hour: 12),
        (name: 'sunny-afternoon', code: 0, day: true, hour: 15),
        (name: 'sunny-sunset', code: 0, day: true, hour: 17),
        (name: 'rain-night', code: 63, day: false, hour: 22),
        (name: 'partly-day', code: 1, day: true, hour: 12),
        (name: 'cloudy-day', code: 2, day: true, hour: 12),
        (name: 'overcast-day', code: 3, day: true, hour: 12),
        (name: 'drizzle-day', code: 51, day: true, hour: 12),
        (name: 'light-rain-day', code: 61, day: true, hour: 12),
        (name: 'rain-day', code: 63, day: true, hour: 12),
        (name: 'heavy-day', code: 65, day: true, hour: 12),
        (name: 'storm-day', code: 95, day: true, hour: 12),
        (name: 'fog-day', code: 45, day: true, hour: 12),
        (name: 'clear-night', code: 0, day: false, hour: 22),
        (name: 'partly-night', code: 1, day: false, hour: 22),
        (name: 'overcast-night', code: 3, day: false, hour: 22),
        (name: 'drizzle-night', code: 51, day: false, hour: 22),
        (name: 'heavy-night', code: 65, day: false, hour: 22),
        (name: 'storm-night', code: 95, day: false, hour: 22),
        (name: 'fog-night', code: 45, day: false, hour: 22),
      ];
      for (final item in cases) {
        final api = ApiClient(
          AppConfig('http://fixture.invalid'),
          transport: MockClient((request) async {
            if (request.url.path.endsWith('current')) {
              return jsonReply(
                jsonEncode({
                  ...weatherJson(900),
                  'areaName': 'Khu vực kiểm thử',
                  'temperatureC': 24,
                  'apparentTemperatureC': 26,
                  'relativeHumidityPercent': 80,
                  'windSpeedKmh': 10,
                  'precipitationMm': item.code >= 51 ? 0.2 : 0,
                  'intervalSeconds': 900,
                  'weatherCode': item.code,
                  'isDay': item.day,
                  'validAt': DateTime.utc(
                    2026,
                    11,
                    28,
                    item.hour - 7,
                  ).toIso8601String(),
                  'fetchedAt': '2026-11-28T15:10:00Z',
                }),
                200,
              );
            }
            return jsonReply(
              jsonEncode({
                ...forecastJson(900),
                'hourly': [
                  for (var hour = 0; hour < 6; hour++)
                    {
                      'validAt': DateTime.utc(
                        2026,
                        11,
                        28,
                        item.hour - 7,
                      ).add(Duration(hours: hour)).toIso8601String(),
                      'temperatureC': 24 - hour,
                      'weatherCode': item.code,
                      'precipitationProbabilityPercent': item.code >= 51
                          ? 80
                          : 0,
                    },
                ],
                'daily': [
                  {
                    'date': '2026-11-28',
                    'minTemperatureC': 20,
                    'maxTemperatureC': 27,
                    'weatherCode': item.code,
                  },
                ],
              }),
              200,
            );
          }),
        );
        final model = WeatherViewModel(WeatherRepository(api));
        await model.select(
          Area.fromJson({...areaJson(900), 'name': 'Khu vực kiểm thử'}),
        );
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey(item.name),
            theme: buildTheme(),
            home: Scaffold(
              body: WeatherView(model: model, areas: AreasRepository(api)),
              bottomNavigationBar: AppBottomNavigation(
                selectedIndex: 0,
                onSelected: (_) {},
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 700));
        expect(tester.takeException(), isNull);
        expect(find.byType(AppBottomNavigation), findsOneWidget);
        final effect = find.byType(MobileWeatherAtmosphere);
        final overlay = tester.state(effect);
        final background = tester.widget<WeatherBackground>(
          find.byType(WeatherBackground),
        );
        final media = WeatherMedia.forMobileSky(
          background.scene,
          background.period!,
        );
        final video = find.byType(VideoPlayer);
        if (media.video != null) {
          await waitFor(tester, () => video.evaluate().isNotEmpty);
          final player = tester.widget<VideoPlayer>(video).controller;
          expect(player.value.isPlaying, true, reason: item.name);
          await waitFor(tester, () => player.value.position > Duration.zero);
          expect(tester.state(effect), same(overlay), reason: item.name);
        } else {
          expect(video, findsNothing, reason: item.name);
        }
        await capture(tester, 'weather-background-fixture-${item.name}');
        if (item.name == 'rain-day' || item.name == 'cloudy-day') {
          await Future<void>.delayed(const Duration(milliseconds: 800));
          await tester.pump(const Duration(milliseconds: 800));
          await capture(tester, 'weather-motion-next-${item.name}');
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(milliseconds: 300));
        model.dispose();
        api.close();
      }
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              disableAnimations: true,
            ),
            child: WeatherBackground(
              scene: WeatherScene.heavyRain,
              period: WeatherPeriod.noon,
              animate: true,
              mobileSky: true,
              child: const SizedBox(
                height: 700,
                child: Text('Giảm chuyển động'),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(VideoPlayer), findsNothing);
      expect(find.byType(MobileWeatherAtmosphere), findsNothing);
      await capture(tester, 'weather-background-reduced-motion');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 300));
    },
  );
}
