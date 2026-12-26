import 'dart:async';
import 'dart:convert';

import 'package:flood_ai/app/app.dart';
import 'package:flood_ai/app/app_dependencies.dart';
import 'package:flood_ai/core/config/app_config.dart';
import 'package:flood_ai/core/network/api_client.dart';
import 'package:flood_ai/features/community/views/community_view.dart';
import 'package:flood_ai/features/weather/repositories/weather_selection_store.dart';
import 'package:flood_ai/features/weather/views/weather_view.dart';
import 'package:flood_ai/shared/widgets/app_bottom_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fixtures.dart';
import 'support/flow_fixtures.dart';

void main() {
  testWidgets(
    'weather widget opens its area at startup and while app is open',
    (tester) async {
      const channel = MethodChannel('floodai/weather_widget');
      final messenger = tester.binding.defaultBinaryMessenger;
      final published = <(String, int)>[];
      final forecasts = <int>[];
      int? pendingArea = 1;
      messenger.setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'takeArea':
            final id = pendingArea;
            pendingArea = null;
            return id == null ? null : jsonEncode(areaJson(id));
          case 'publish':
            final args = Map<String, dynamic>.from(call.arguments as Map);
            final data = jsonDecode(args['snapshot'] as String) as Map;
            published.add((args['origin'] as String, data['areaId'] as int));
            return true;
          case 'publishForecast':
            final envelope = call.arguments as Map;
            final snapshot = jsonDecode(envelope['snapshot'] as String) as Map;
            forecasts.add(snapshot['areaId'] as int);
            return true;
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final selection = MemoryWeatherSelectionStore()
        ..value = const WeatherSelection.manual('area_3');
      final dependencies = AppDependencies(
        ApiClient(
          AppConfig('https://example.test'),
          transport: MockClient((request) async {
            final id = int.tryParse(
              request.url.queryParameters['areaId'] ?? '',
            );
            if (id == null) return flowReply([]);
            return flowReply(
              request.url.path.endsWith('/current')
                  ? weatherJson(id)
                  : forecastJson(id),
            );
          }),
        ),
        locationStore: selection,
        store: MemoryTokenStore(),
      );
      addTearDown(dependencies.dispose);
      await dependencies.session.restore();
      await tester.pumpWidget(FloodAiApp(dependencies: dependencies));
      await tester.pumpAndSettle();
      expect(find.text('Khu vực 1'), findsWidgets);
      expect(published, [('https://example.test', 1)]);

      await tester.tap(find.byKey(const ValueKey('tab-1')));
      await tester.pumpAndSettle();
      pendingArea = 2;
      await messenger.handlePlatformMessage(
        channel.name,
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('areaAvailable'),
        ),
        (_) {},
      );
      await tester.pumpAndSettle();
      expect(find.text('Khu vực 2'), findsWidgets);
      final weather = tester
          .widget<WeatherView>(find.byType(WeatherView))
          .model;
      expect(
        weather.current?.areaId,
        2,
        reason: 'busy=${weather.busy}, error=${weather.currentError?.message}',
      );
      expect(published, [
        ('https://example.test', 1),
        ('https://example.test', 2),
      ]);
      expect(selection.value!.areaCode, 'area_3');
      expect(forecasts, [1, 2]);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'river widget opens the requested station on cold and warm launches',
    (tester) async {
      const channel = MethodChannel('floodai/weather_widget');
      final messenger = tester.binding.defaultBinaryMessenger;
      final second = flowLocationJson('thanh_my')..['name'] = 'Thạnh Mỹ';
      final stations = [flowLocationJson(), second];
      var position = 1;
      final published = <String>[];
      final payloads = <Map>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'takeArea') {
          return jsonEncode({'river': stations[position]});
        }
        if (call.method == 'publishRiver') {
          final args = call.arguments as Map;
          final data = jsonDecode(args['snapshot'] as String) as Map;
          payloads.add(data);
          published.add(data['stationCode'] as String);
          return true;
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final selection = MemoryWeatherSelectionStore()
        ..value = const WeatherSelection.manual('area_3');
      final dependencies = AppDependencies(
        ApiClient(
          AppConfig('https://example.test'),
          transport: MockClient((request) async {
            if (request.url.path.endsWith('/forecast-locations')) {
              return flowReply(stations);
            }
            if (request.url.path.endsWith('/flow-forecasts/thanh_my')) {
              return flowReply(
                flowForecastJson('thanh_my')..['stationName'] = 'Thạnh Mỹ',
              );
            }
            return flowTransport(request);
          }),
        ),
        locationStore: selection,
        store: MemoryTokenStore(),
      );
      addTearDown(dependencies.dispose);
      await dependencies.session.restore();
      await tester.pumpWidget(FloodAiApp(dependencies: dependencies));
      await tester.pumpAndSettle();
      expect(find.text('Thạnh Mỹ'), findsWidgets);
      expect(published, ['thanh_my']);
      await tester.tap(find.byKey(const ValueKey('tab-1')));
      await tester.pumpAndSettle();
      position = 0;
      await messenger.handlePlatformMessage(
        channel.name,
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('areaAvailable'),
        ),
        (_) {},
      );
      await tester.pumpAndSettle();
      expect(find.text('Nông Sơn'), findsWidgets);
      expect(published, ['thanh_my', 'nong_son']);
      for (final data in payloads) {
        expect(data['dayBasis'], 'GMT_PROVIDER_DAILY_LABEL');
        expect(data['dischargeUnit'], 'm3/s');
      }
      expect(selection.value!.areaCode, 'area_3');
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Android hides navigation on subroutes and restores weather after Back',
    (tester) async {
      final dependencies = AppDependencies(
        ApiClient(
          AppConfig('http://localhost:5289'),
          transport: MockClient(
            (r) async => jsonReply(jsonEncode([areaJson(1)]), 200),
          ),
        ),
        locationStore: MemoryWeatherSelectionStore(),
        store: MemoryTokenStore(),
      );
      await dependencies.session.restore();
      await tester.pumpWidget(FloodAiApp(dependencies: dependencies));
      await tester.pumpAndSettle();
      expect(find.byType(AppBottomNavigation), findsOneWidget);
      await tester.tap(find.text('Chọn khu vực xem thời tiết'));
      await tester.pumpAndSettle();
      expect(find.text('Chọn khu vực'), findsOneWidget);
      expect(find.byType(AppBottomNavigation), findsNothing);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tab-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Khám phá khu vực'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Khu vực 1').first);
      await tester.pumpAndSettle();
      expect(find.text('Cộng đồng tại khu vực'), findsOneWidget);
      expect(find.byType(AppBottomNavigation), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AppBottomNavigation), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('tab-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('community-area')));
      await tester.pumpAndSettle();
      expect(find.byType(BackButton), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(CommunityView), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('tab-0')));
      await tester.pumpAndSettle();
      expect(find.text('Chọn khu vực xem thời tiết'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('tab-4')));
      await tester.pumpAndSettle();
      expect(find.text('Chưa đăng nhập'), findsOneWidget);
      expect(find.byType(AppBottomNavigation), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('tab-1')));
      await tester.pumpAndSettle();
      expect(find.text('Khám phá khu vực'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      dependencies.dispose();
    },
  );

  testWidgets('all five tabs keep their routes, scroll and loaded data', (
    tester,
  ) async {
    final calls = <String, int>{};
    final locations = Completer<http.Response>();
    final dependencies = AppDependencies(
      ApiClient(
        AppConfig('http://localhost:5289'),
        transport: MockClient((request) async {
          final path = request.url.path;
          calls.update(path, (count) => count + 1, ifAbsent: () => 1);
          if (path == '/api/v1/areas') {
            return jsonReply(
              jsonEncode([for (var id = 1; id <= 30; id++) areaJson(id)]),
              200,
            );
          }
          if (path == '/api/v1/forecast-locations') return locations.future;
          return flowTransport(request);
        }),
      ),
      locationStore: MemoryWeatherSelectionStore(),
      store: MemoryTokenStore(),
    );
    addTearDown(dependencies.dispose);
    await dependencies.session.restore();
    await tester.pumpWidget(FloodAiApp(dependencies: dependencies));
    await tester.pumpAndSettle();

    Finder tab(int index) => find.byKey(ValueKey('tab-$index'));
    int selected() => tester
        .widget<AppBottomNavigation>(find.byType(AppBottomNavigation))
        .selectedIndex;
    Future<void> select(int index) async {
      await tester.tap(tab(index));
      await tester.pumpAndSettle();
      expect(selected(), index);
    }

    expect(selected(), 0);
    await tester.tap(find.text('Chọn khu vực xem thời tiết'));
    await tester.pumpAndSettle();
    final areaList = find.byType(Scrollable).first;
    expect(find.byType(AppBottomNavigation), findsNothing);
    final viewport = tester.getRect(areaList);

    await tester.drag(areaList, const Offset(0, -650));
    await tester.pumpAndSettle();
    final position = tester.state<ScrollableState>(areaList).position;
    final before = position.pixels;
    expect(before, greaterThan(0));
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('Khu vực 30')).bottom,
      lessThan(viewport.bottom),
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await select(1);
    expect(find.text('Khám phá khu vực'), findsOneWidget);
    await select(2);
    expect(find.byType(CommunityView), findsOneWidget);
    await tester.tap(tab(3));
    await tester.pump();
    expect(selected(), 3);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics && widget.properties.label == 'Đang tải dự báo',
      ),
      findsOneWidget,
    );
    locations.complete(flowReply([flowLocationJson()]));
    await tester.pumpAndSettle();
    expect(find.text('Nông Sơn'), findsOneWidget);
    final firstVisitCalls = Map<String, int>.of(calls);
    expect(firstVisitCalls['/api/v1/forecast-locations'], 1);
    await select(4);
    expect(find.text('Chưa đăng nhập'), findsOneWidget);
    expect(find.text('Giới thiệu FloodAI'), findsOneWidget);
    expect(find.text('Nguồn dữ liệu'), findsNothing);
    expect(find.text('Kiểm tra kết nối'), findsNothing);

    for (final index in [1, 3, 2, 4, 0]) {
      await tester.tap(tab(index));
      await tester.pump(const Duration(milliseconds: 30));
      expect(selected(), index);
      expect(
        tester.widget<IndexedStack>(find.byType(IndexedStack)).index,
        index,
      );
    }
    await tester.pumpAndSettle();
    expect(find.text('Chọn khu vực xem thời tiết'), findsOneWidget);
    expect(calls, firstVisitCalls);

    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pump();
    await tester.tap(tab(4));
    await tester.pump();
    expect(
      tester.getCenter(find.byKey(const ValueKey('bottom-navigation-pill'))).dx,
      closeTo(tester.getCenter(tab(4)).dx, .01),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
