import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flood_ai/core/config/app_config.dart';
import 'package:flood_ai/core/network/api_client.dart';
import 'package:flood_ai/core/theme/app_theme.dart';
import 'package:flood_ai/features/areas/models/area.dart';
import 'package:flood_ai/features/areas/repositories/areas_repository.dart';
import 'package:flood_ai/features/areas/view_models/areas_view_model.dart';
import 'package:flood_ai/features/areas/views/areas_view.dart';
import 'package:flood_ai/features/weather/models/weather.dart';
import 'package:flood_ai/features/weather/presentation/weather_format.dart';
import 'package:flood_ai/features/weather/repositories/weather_repository.dart';
import 'package:flood_ai/features/weather/view_models/weather_view_model.dart';
import 'package:flood_ai/features/weather/views/weather_view.dart';
import 'package:flood_ai/features/weather/views/widgets/weather_background.dart';
import 'package:flood_ai/shared/widgets/app_bottom_navigation.dart';
import 'support/fixtures.dart';

Map<String, Object?> currentData(int id) => {
  ...weatherJson(id),
  'validAt': '2026-11-27T14:15:00+07:00',
  'fetchedAt': '2026-11-27T14:16:00+07:00',
  'temperatureC': 17.1,
  'apparentTemperatureC': 18,
  'relativeHumidityPercent': 90,
  'windSpeedKmh': 6.3,
  'precipitationMm': 0,
  'intervalSeconds': 900,
  'weatherCode': 61,
  'isDay': true,
};
Map<String, Object?> forecastData(int id) => {
  ...forecastJson(id),
  'hourly': [
    for (var h = 14; h < 24; h++)
      {
        'validAt': '2026-11-27T$h:00:00+07:00',
        'temperatureC': h == 15 ? null : 17,
        'weatherCode': h == 15 ? null : 1,
        'precipitationProbabilityPercent': h == 14 ? 87 : 20,
      },
  ],
  'daily': [
    for (var d = 0; d < 7; d++)
      {
        'date': DateTime.utc(
          2026,
          11,
          27,
        ).add(Duration(days: d)).toIso8601String().substring(0, 10),
        'minTemperatureC': d == 1 ? null : 16,
        'maxTemperatureC': 25,
        'maxPrecipitationProbabilityPercent': 30,
        'weatherCode': 3,
      },
  ],
};

ApiClient client(Future<http.Response> Function(http.Request) fn) =>
    ApiClient(AppConfig('http://localhost:5289'), transport: MockClient(fn));
http.Response weatherReply(http.Request request) {
  final id = int.parse(request.url.queryParameters['areaId']!);
  return jsonReply(
    jsonEncode(
      request.url.path.endsWith('current') ? currentData(id) : forecastData(id),
    ),
    200,
  );
}

void main() {
  test(
    'source timezone, nullable numbers and unknown conditions are preserved',
    () {
      expect(
        WeatherFormat.clock(
          DateTime.parse('2026-11-27T07:15:00Z'),
          'Asia/Ho_Chi_Minh',
        ),
        '14:15',
      );
      expect(
        WeatherFormat.dateKey(
          DateTime.parse('2026-11-27T20:00:00Z'),
          'Asia/Ho_Chi_Minh',
        ),
        '2026-11-28',
      );
      expect(WeatherFormat.number(6.3, decimals: 1), '6,3');
      expect(WeatherFormat.temperature(null), '—');
      expect(WeatherFormat.number(null), 'Chưa có dữ liệu');
      expect(weatherScene(999, false), WeatherScene.neutralNight);
      expect(weatherScene(71, true), WeatherScene.neutral);
    },
  );
  test(
    'current can succeed independently from forecast; retry repairs only real data',
    () async {
      var fail = true;
      final api = client(
        (r) async => fail && r.url.path.endsWith('forecast')
            ? jsonReply('{}', 503)
            : weatherReply(r),
      );
      final vm = WeatherViewModel(WeatherRepository(api));
      await vm.select(Area.fromJson(areaJson(1)));
      expect(vm.current!.temperature, 17.1);
      expect(vm.forecast, isNull);
      expect(vm.forecastError, isNotNull);
      fail = false;
      await vm.refresh();
      expect(vm.forecast!.daily.length, 7);
      expect(vm.forecastError, isNull);
      expect(vm.currentForecastHour!.probability, 87);
      expect(
        vm.upcomingHours.first.validAt,
        DateTime.parse('2026-11-27T15:00:00+07:00'),
      );
      vm.dispose();
      api.close();
    },
  );
  test('forecast remains usable when current request fails', () async {
    final api = client(
      (r) async => r.url.path.endsWith('current')
          ? jsonReply('{}', 503)
          : weatherReply(r),
    );
    final vm = WeatherViewModel(WeatherRepository(api));
    await vm.select(Area.fromJson(areaJson(1)));
    expect(vm.current, isNull);
    expect(vm.currentError, isNotNull);
    expect(vm.forecast!.daily.length, 7);
    expect(vm.currentForecastHour, isNull);
    vm.dispose();
    api.close();
  });
  test(
    'refresh keeps same-area data but switching clears it before network resolves',
    () async {
      var fail = false;
      final pending = Completer<http.Response>();
      final api = client((r) async {
        if (r.url.queryParameters['areaId'] == '2') return pending.future;
        return fail ? jsonReply('{}', 503) : weatherReply(r);
      });
      final vm = WeatherViewModel(WeatherRepository(api));
      await vm.select(Area.fromJson(areaJson(1)));
      fail = true;
      await vm.refresh();
      expect(vm.current!.areaId, 1);
      expect(vm.currentError, isNotNull);
      final next = vm.select(Area.fromJson(areaJson(2)));
      expect(vm.area!.id, 2);
      expect(vm.current, isNull);
      expect(vm.forecast, isNull);
      expect(vm.busy, true);
      pending.complete(jsonReply('{}', 503));
      await next;
      expect(vm.current, isNull);
      expect(vm.forecast, isNull);
      vm.dispose();
      api.close();
    },
  );
  test(
    'response with a different area ID cannot be shown under selected area name',
    () async {
      final api = client(
        (r) async => jsonReply(
          jsonEncode(
            r.url.path.endsWith('current') ? currentData(9) : forecastData(9),
          ),
          200,
        ),
      );
      final vm = WeatherViewModel(WeatherRepository(api));
      await vm.select(Area.fromJson(areaJson(1)));
      expect(vm.current, isNull);
      expect(vm.forecast, isNull);
      expect(vm.currentError, isNotNull);
      vm.dispose();
      api.close();
    },
  );
  test(
    'debounce invalidates old search immediately and retry keeps the latest query',
    () async {
      final pending = Completer<http.Response>();
      final queries = <String?>[];
      var fail = true;
      final api = client((r) async {
        queries.add(r.url.queryParameters['search']);
        if (r.url.queryParameters['search'] == 'Hải') return pending.future;
        return fail
            ? jsonReply('{}', 503)
            : jsonReply(jsonEncode([areaJson(2)]), 200);
      });
      final vm = AreasViewModel(AreasRepository(api));
      final old = vm.search('Hải', weatherOnly: true);
      vm.changeQuery('Đà', weatherOnly: true);
      pending.complete(jsonReply(jsonEncode([areaJson(1)]), 200));
      await old;
      expect(vm.areas, isEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 450));
      expect(vm.error, isNotNull);
      fail = false;
      await vm.retry();
      expect(vm.areas.single.id, 2);
      expect(queries, ['Hải', 'Đà', 'Đà']);
      vm.dispose();
      api.close();
    },
  );
  for (final size in [
    const Size(390, 844),
    const Size(320, 640),
    const Size(768, 1024),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('Main scroll and bottom bar fit $size at text scale $scale', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final api = client((r) async => weatherReply(r));
        final vm = WeatherViewModel(WeatherRepository(api));
        await vm.select(Area.fromJson(areaJson(1)));
        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(scale),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: Scaffold(
              body: WeatherView(model: vm, areas: AreasRepository(api)),
              bottomNavigationBar: AppBottomNavigation(
                selectedIndex: 0,
                onSelected: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('current-temperature')),
          findsOneWidget,
        );
        final scroll = find
            .descendant(
              of: find.byKey(const PageStorageKey('weather-scroll')),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(
          find.text('Mưa trong 15 phút'),
          120,
          scrollable: scroll,
        );
        expect(find.text('Mưa trong 15 phút'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Nguồn dữ liệu thời tiết'),
          240,
          scrollable: scroll,
          maxScrolls: 40,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Nguồn dữ liệu thời tiết'));
        await tester.pumpAndSettle();
        final copySource = find.ancestor(
          of: find.text('Sao chép địa chỉ nguồn'),
          matching: find.byWidgetPredicate((widget) => widget is TextButton),
        );
        await tester.scrollUntilVisible(copySource, 120, scrollable: scroll);
        await tester.pumpAndSettle();
        expect(find.byType(SelectableText), findsNothing);
        expect(find.text('Giờ Việt Nam (UTC+7)'), findsOneWidget);
        expect(copySource.hitTestable(), findsOneWidget);
        if (size.width == 320 && scale == 2) {
          String? copied;
          final messenger = tester.binding.defaultBinaryMessenger;
          messenger.setMockMethodCallHandler(SystemChannels.platform, (
            call,
          ) async {
            if (call.method == 'Clipboard.setData') {
              copied =
                  (call.arguments as Map<Object?, Object?>)['text'] as String?;
            }
            return null;
          });
          addTearDown(
            () => messenger.setMockMethodCallHandler(
              SystemChannels.platform,
              null,
            ),
          );
          await tester.tap(copySource);
          await tester.pumpAndSettle();
          expect(copied, 'https://open-meteo.com');
          expect(find.text('Đã sao chép địa chỉ nguồn.'), findsOneWidget);
        }
        expect(find.byType(AppBottomNavigation), findsOneWidget);
        expect(
          tester.getBottomRight(find.byType(AppBottomNavigation)).dy,
          lessThanOrEqualTo(size.height),
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        vm.dispose();
        api.close();
      });
    }
  }
  testWidgets(
    'missing background asset falls back without a render exception',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: WeatherBackground(
            scene: WeatherScene.rainy,
            assetOverride: 'assets/weather/does-not-exist.jpg',
            child: Text('Nội dung vẫn đọc được'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Nội dung vẫn đọc được'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('picker supports keyboard and large text without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    final api = client((r) async => jsonReply(jsonEncode([areaJson(1)]), 200));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: AreasView(
            repository: AreasRepository(api),
            picker: true,
            weatherOnly: true,
          ),
          bottomNavigationBar: AppBottomNavigation(
            selectedIndex: 0,
            onSelected: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('area-search')), 'Hải');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.byType(AppBottomNavigation), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    api.close();
  });
}
