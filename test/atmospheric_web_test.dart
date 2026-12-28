import 'package:flood_ai/app/navigation/floating_web_navigation.dart';
import 'package:flood_ai/core/config/app_config.dart';
import 'package:flood_ai/core/network/api_client.dart';
import 'package:flood_ai/core/session/session_controller.dart';
import 'package:flood_ai/core/theme/fluid_web_theme.dart';
import 'package:flood_ai/features/areas/repositories/areas_repository.dart';
import 'package:flood_ai/features/auth/repositories/auth_repository.dart';
import 'package:flood_ai/features/flow/repositories/flow_repository.dart';
import 'package:flood_ai/features/flow/view_models/flow_view_models.dart';
import 'package:flood_ai/features/flow/views/flow_web_workspace.dart';
import 'package:flood_ai/features/weather/models/weather.dart';
import 'package:flood_ai/features/weather/views/widgets/atmospheric_scene.dart';
import 'package:flood_ai/features/weather/views/widgets/fluid_hourly_forecast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'support/fixtures.dart';
import 'support/flow_fixtures.dart';

CurrentWeather _weather(int code, bool? day) => CurrentWeather.fromJson({
  'areaId': 1,
  'areaName': 'Huế',
  'source': 'test',
  'sourceUrl': 'https://example.org',
  'dataOrigin': 'test',
  'timeZone': 'Asia/Ho_Chi_Minh',
  'validAt': '2026-04-20T15:00:00Z',
  'fetchedAt': '2026-04-20T15:01:00Z',
  'weatherCode': code,
  'isDay': day,
});

void main() {
  setUpAll(() => initializeDateFormatting('vi'));
  testWidgets('River filter and scroll preserve independent state on resize', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 820);
    addTearDown(tester.view.reset);
    final api = ApiClient(
      AppConfig('http://localhost:5291'),
      transport: MockClient((r) async => flowTransport(r)),
    );
    final session = SessionController(
      api,
      AuthRepository(api),
      MemoryTokenStore(),
    );
    final repository = FlowRepository(api);
    final catalog = FlowCatalogViewModel(repository);
    final follows = FlowFollowsViewModel(repository, session);
    addTearDown(api.close);
    addTearDown(session.dispose);
    addTearDown(catalog.dispose);
    addTearDown(follows.dispose);
    await catalog.initialize();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFluidWebTheme(dark: true),
        home: FlowWebWorkspace(
          model: catalog,
          follows: follows,
          areas: AreasRepository(api),
          onSignIn: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final filter = find.byKey(const PageStorageKey('web-flow-basins'));
    await tester.ensureVisible(filter);
    await tester.tap(filter);
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const PageStorageKey('web-flow-catalog')),
      const Offset(0, -185),
    );
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(360, 800);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Tất cả lưu vực'), findsOneWidget);
    await tester.ensureVisible(find.text('Lọc lưu vực'));
    await tester.tap(find.text('Lọc lưu vực'));
    await tester.pumpAndSettle();
    expect(find.text('Tất cả lưu vực'), findsNothing);
  });

  test('Web scene follows day flag, local time and WMO conditions', () {
    expect(resolveWebSky(null).scene, WeatherScene.neutral);
    for (final (code, day, night) in [
      (0, WeatherScene.sunny, WeatherScene.night),
      (1, WeatherScene.partlyCloudy, WeatherScene.partlyCloudyNight),
      (3, WeatherScene.overcast, WeatherScene.overcastNight),
      (45, WeatherScene.fog, WeatherScene.fogNight),
      (51, WeatherScene.drizzle, WeatherScene.drizzleNight),
      (63, WeatherScene.rainy, WeatherScene.rainyNight),
      (65, WeatherScene.heavyRain, WeatherScene.heavyRainNight),
      (95, WeatherScene.storm, WeatherScene.stormNight),
    ]) {
      expect(resolveWebSky(_weather(code, true)).scene, day);
      expect(resolveWebSky(_weather(code, false)).scene, night);
      expect(resolveWebSky(_weather(code, null)).scene, night);
    }
  });

  testWidgets('All five tabs remain actionable across web breakpoints', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var active = 0;
    for (final w in [1920.0, 1440.0, 1280.0, 768.0, 430.0, 360.0]) {
      tester.view.physicalSize = Size(w, 840);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildFluidWebTheme(dark: w > 430),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, update) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(disableAnimations: w <= 430),
                child: FloatingWebNavigation(
                  selectedIndex: active,
                  onSelected: (value) => update(() => active = value),
                  onLogin: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      const tabs = [
        'Thời tiết',
        'Khu vực',
        'Cộng đồng',
        'Sông ngòi',
        'Cá nhân',
      ];
      for (final i in [3, 1, 4, 2, 0]) {
        await tester.tap(
          w < 720 ? find.byTooltip(tabs[i]) : find.text(tabs[i]),
        );
        await tester.pump(const Duration(milliseconds: 35));
        expect(active, i);
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'Hourly chart switches metric with incomplete forecast on small web',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: buildFluidWebTheme(dark: true),
          home: Scaffold(
            body: ListView(
              children: [
                FluidHourlyForecast(
                  hours: [
                    for (var i = 0; i < 12; i++)
                      HourlyWeather.fromJson({
                        'validAt': DateTime.utc(
                          2026,
                          4,
                          20,
                          i,
                        ).toIso8601String(),
                        if (i != 2) 'temperatureC': 20 + i,
                        if (i != 1) 'precipitationProbabilityPercent': 40 + i,
                      }),
                  ],
                  zone: 'Asia/Ho_Chi_Minh',
                ),
              ],
            ),
          ),
        ),
      );
      for (final title in ['Xác suất mưa', 'Nhiệt độ']) {
        await tester.tap(find.text(title));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, title))
              .selected,
          isTrue,
        );
        expect(tester.takeException(), isNull);
      }
    },
  );
}
