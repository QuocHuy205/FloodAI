import 'package:flood_ai/features/weather/repositories/weather_selection_store.dart';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flood_ai/app/app.dart';
import 'package:flood_ai/app/app_dependencies.dart';
import 'package:flood_ai/core/config/app_config.dart';
import 'package:flood_ai/core/network/api_client.dart';
import 'package:flood_ai/core/session/session_controller.dart';
import 'package:flood_ai/features/areas/models/area.dart';
import 'package:flood_ai/features/auth/repositories/auth_repository.dart';
import 'package:flood_ai/features/administration/repositories/admin_repository.dart';
import 'package:flood_ai/features/administration/models/moderation.dart';
import 'package:flood_ai/features/flow/models/flow.dart';
import 'package:flood_ai/features/flow/views/flow_detail_view.dart';
import 'package:flood_ai/features/flow/repositories/flow_repository.dart';
import 'package:flood_ai/features/flow/view_models/flow_view_models.dart';
import 'package:flood_ai/features/weather/models/weather.dart';
import 'package:flood_ai/features/weather/views/widgets/weather_source.dart';
import 'package:flood_ai/shared/widgets/app_bottom_navigation.dart';
import 'support/fixtures.dart';
import 'support/flow_fixtures.dart';

ApiClient client(FutureOr<http.Response> Function(http.Request) handler) =>
    ApiClient(
      AppConfig('http://localhost:5291'),
      transport: MockClient((r) async => handler(r)),
    );

Future<void> captureFlow(GlobalKey key, String name) async {
  if (!const bool.fromEnvironment('CAPTURE_FLOW')) return;
  final boundary =
      key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 2);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File('build/ui-check/$name.png');
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes!.buffer.asUint8List());
  image.dispose();
}

void main() {
  setUpAll(() async {
    final font = FontLoader('BeVietnamPro')
      ..addFont(rootBundle.load('assets/fonts/BeVietnamPro-Regular.ttf'));
    await font.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    await (FontLoader(
          'FloodSymbols',
        )..addFont(rootBundle.load('assets/fonts/MaterialSymbolsOutlined.ttf')))
        .load();
  });
  test(
    'catalog and forecast use code endpoints without per-station legacy calls',
    () async {
      final paths = <String>[];
      final api = client((r) {
        paths.add(r.url.path);
        return flowTransport(r);
      });
      final vm = FlowCatalogViewModel(FlowRepository(api));
      await vm.initialize();
      expect(vm.error, isNull);
      expect(vm.locations.length, 2);
      expect(paths, ['/api/v1/river-basins', '/api/v1/forecast-locations']);
      vm.search('nong son');
      expect(vm.matching(vm.basins.single).single.code, 'nong_son');
      final data = await vm.repository.forecast('nong_son');
      expect(data.days.length, 8);
      expect(data.days.first.date, '2026-11-29');
      expect(data.days.first.discharge, 150);
      expect(data.official, isFalse);
      vm.dispose();
      api.close();
    },
  );
  test('unsupported location never makes a forecast request', () async {
    var calls = 0;
    final api = client((r) {
      calls++;
      return flowReply({}, 500);
    });
    final vm = FlowForecastViewModel(
      FlowRepository(api),
      FlowLocation.fromJson(flowLocationJson('kim_long', false)),
    );
    await vm.refresh();
    expect(calls, 0);
    expect(vm.data, isNull);
    vm.dispose();
    api.close();
  });
  test(
    'changed area clears old data and late responses cannot replace selection',
    () async {
      final late = Completer<http.Response>();
      final api = client((r) {
        final area = r.url.queryParameters['areaCode'];
        if (area == 'area_1' && r.url.path.endsWith('river-basins')) {
          return late.future;
        }
        if (r.url.path.endsWith('/hydrology')) {
          return flowReply({'mappingStatus': 'UNMAPPED'});
        }
        return flowReply([]);
      });
      final vm = FlowCatalogViewModel(FlowRepository(api));
      final first = vm.selectArea(Area.fromJson(areaJson(1)));
      await vm.selectArea(Area.fromJson(areaJson(2)));
      late.complete(flowReply([flowBasinJson()]));
      await first;
      expect(vm.area!.id, 2);
      expect(vm.basins, isEmpty);
      expect(vm.mappingStatus, 'UNMAPPED');
      vm.dispose();
      api.close();
    },
  );
  test(
    'newer refresh wins and 503 is retryable without sample fallback',
    () async {
      final late = Completer<http.Response>();
      var count = 0;
      final api = client((r) {
        count++;
        if (count == 1) return late.future;
        if (count == 2) return flowReply({}, 503);
        return flowReply(flowForecastJson());
      });
      final vm = FlowForecastViewModel(
        FlowRepository(api),
        FlowLocation.fromJson(flowLocationJson()),
      );
      final first = vm.refresh();
      await vm.refresh();
      late.complete(flowReply(flowForecastJson()));
      await first;
      expect(vm.data, isNull);
      expect(vm.error!.statusCode, 503);
      await vm.refresh();
      expect(vm.data!.code, 'nong_son');
      expect(vm.error, isNull);
      vm.dispose();
      api.close();
    },
  );
  test('unknown identity and invalid flow cannot be displayed', () async {
    final api = client((r) => flowReply(flowForecastJson('thanh_my')));
    final vm = FlowForecastViewModel(
      FlowRepository(api),
      FlowLocation.fromJson(flowLocationJson()),
    );
    await vm.refresh();
    expect(vm.data, isNull);
    expect(vm.error, isNotNull);
    final invalid = flowForecastJson();
    (invalid['dailyForecasts'] as List).first['dischargeM3s'] = -1;
    expect(() => FlowForecast.fromJson(invalid), throwsFormatException);
    vm.dispose();
    api.close();
  });
  test(
    '422/429/503 remain explicit failures, never zero-valued forecasts',
    () async {
      for (final code in [422, 429, 503]) {
        final api = client((r) => flowReply({}, code));
        final vm = FlowForecastViewModel(
          FlowRepository(api),
          FlowLocation.fromJson(flowLocationJson()),
        );
        await vm.refresh();
        expect(vm.error!.statusCode, code);
        expect(vm.data, isNull);
        expect(flowError(vm.error!), isNotEmpty);
        vm.dispose();
        api.close();
      }
    },
  );
  test(
    'follow uses FORECAST_LOCATION code and logout discards in-flight results',
    () async {
      final late = Completer<http.Response>();
      final writes = <String>[];
      var followed = false, reads = 0;
      final api = client((r) {
        if (r.url.path.endsWith('/login')) {
          return flowReply({
            'accessToken': 'test',
            'expiresAt': DateTime.now()
                .toUtc()
                .add(const Duration(hours: 1))
                .toIso8601String(),
            'user': accountJson,
          });
        }
        expect(r.headers['Authorization'], 'Bearer test');
        if (r.method == 'PUT') {
          writes.add(r.url.path);
          followed = true;
          return http.Response('', 204);
        }
        reads++;
        if (reads == 3) return late.future;
        return flowReply({
          'areas': [],
          'forecasts': followed
              ? [
                  {
                    'targetType': 'FORECAST_LOCATION',
                    'targetCode': 'nong_son',
                    'displayName': 'Nông Sơn',
                    'available': true,
                  },
                ]
              : [],
        });
      });
      final session = SessionController(
        api,
        AuthRepository(api),
        MemoryTokenStore(),
      );
      await session.login('test@example.com', 'test');
      final vm = FlowFollowsViewModel(FlowRepository(api), session);
      await Future<void>.delayed(Duration.zero);
      expect(vm.loaded, true);
      await vm.toggle('FORECAST_LOCATION', 'nong_son');
      expect(writes, ['/api/v1/me/follows/FORECAST_LOCATION/nong_son']);
      expect(vm.contains('FORECAST_LOCATION', 'nong_son'), true);
      final pending = vm.refresh();
      await session.clear();
      late.complete(
        flowReply({
          'areas': [],
          'forecasts': [
            {
              'targetType': 'FORECAST_LOCATION',
              'targetCode': 'nong_son',
              'displayName': 'Nông Sơn',
              'available': true,
            },
          ],
        }),
      );
      await pending;
      expect(vm.items, isEmpty);
      expect(vm.signedIn, false);
      vm.dispose();
      session.dispose();
      api.close();
    },
  );
  test(
    'report resolution sends required reason; empty reason does not send',
    () async {
      var calls = 0;
      final api = client((r) {
        calls++;
        expect(jsonDecode(r.body), {
          'resolution': 'RESOLVED',
          'reason': 'Đã kiểm tra',
        });
        return http.Response('', 204);
      })..token = 'test';
      final repo = AdminRepository(api);
      expect(
        () => repo.resolve(1, ReportResolution.resolved, reason: ' '),
        throwsArgumentError,
      );
      await repo.resolve(1, ReportResolution.resolved, reason: ' Đã kiểm tra ');
      expect(calls, 1);
      api.close();
    },
  );
  testWidgets(
    'weather stale metadata is visible and omitted flag stays unknown',
    (tester) async {
      expect(CurrentWeather.fromJson(weatherJson(1)).isStale, isNull);
      final current = CurrentWeather.fromJson({
        ...weatherJson(1),
        'isStale': true,
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: WeatherSource(current: current, forecast: null)),
        ),
      );
      expect(find.textContaining('Nguồn đang trả dữ liệu cũ'), findsOneWidget);
    },
  );
  testWidgets(
    'Android opens a forecast first and preserves it across the catalog at large text',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final captureKey = GlobalKey();
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final requests = <http.Request>[];
      var responseStatus = 200;
      final api = client((r) {
        requests.add(r);
        if (r.url.path.endsWith('/flow-forecasts/nong_son') &&
            responseStatus != 200) {
          return flowReply({}, responseStatus);
        }
        if (r.url.path.endsWith('/areas')) return flowReply([]);
        return flowTransport(r);
      });
      final deps = AppDependencies(
        api,
        locationStore: MemoryWeatherSelectionStore(),
        store: MemoryTokenStore(),
      );
      await deps.session.restore();
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
          child: RepaintBoundary(
            key: captureKey,
            child: FloodAiApp(dependencies: deps),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tab-3')));
      await tester.pumpAndSettle();
      expect(find.text('Nông Sơn'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('flow-interactive-plot')),
        findsOneWidget,
      );
      final catalog = find.byKey(const ValueKey('mobile-flow-catalog'));
      await tester.tap(catalog);
      await tester.pumpAndSettle();
      expect(find.text('Danh mục sông ngòi'), findsOneWidget);
      await tester.runAsync(
        () => captureFlow(captureKey, 'glofas-catalog-large-text'),
      );
      await tester.ensureVisible(find.text('Nông Sơn'));
      await tester.tap(find.text('Nông Sơn'));
      await tester.pumpAndSettle();
      expect(find.byType(AppBottomNavigation), findsOneWidget);
      expect(
        find.byKey(const ValueKey('flow-interactive-plot')),
        findsOneWidget,
      );
      await tester.runAsync(
        () => captureFlow(captureKey, 'glofas-detail-large-text'),
      );
      await tester.drag(find.byType(ListView).last, const Offset(0, -1800));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Mức tham chiếu dòng chảy'),
        500,
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Mức tham chiếu dòng chảy'), findsOneWidget);
      expect(find.textContaining('Nguồn GloFAS'), findsNothing);
      await tester.tap(catalog);
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Danh mục sông ngòi'), findsNothing);
      await tester.tap(catalog);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Điểm chờ xác minh'));
      await tester.tap(find.text('Điểm chờ xác minh'));
      await tester.pumpAndSettle();
      expect(find.text('Điểm này chưa hỗ trợ dự báo'), findsOneWidget);
      expect(
        requests.any((r) => r.url.path.endsWith('/flow-forecasts/kim_long')),
        false,
      );
      await tester.runAsync(
        () => captureFlow(captureKey, 'glofas-unsupported-large-text'),
      );
      await tester.tap(catalog);
      await tester.pumpAndSettle();
      responseStatus = 503;
      await tester.ensureVisible(find.text('Nông Sơn'));
      await tester.tap(find.text('Nông Sơn'));
      await tester.pumpAndSettle();
      expect(find.text('Tạm thời chưa lấy được dự báo'), findsOneWidget);
      await tester.runAsync(
        () => captureFlow(captureKey, 'glofas-error-large-text'),
      );
      responseStatus = 200;
      await tester.tap(find.text('Thử lại'));
      await tester.pumpAndSettle();
      expect(find.text('Mức tham chiếu dòng chảy'), findsOneWidget);
      responseStatus = 422;
      await tester.tap(find.byTooltip('Làm mới dự báo'));
      await tester.pumpAndSettle();
      expect(find.text('Điểm này chưa hỗ trợ dự báo'), findsOneWidget);
      expect(requests.every((r) => r.method == 'GET'), true);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      deps.dispose();
    },
  );
  test('refresh keeps a stale snapshot while retry runs or fails', () async {
    final pending = Completer<http.Response>();
    var calls = 0;
    final api = client((r) {
      calls++;
      return calls == 1
          ? flowReply(flowForecastJson('nong_son', true))
          : pending.future;
    });
    final model = FlowForecastViewModel(
      FlowRepository(api),
      FlowLocation.fromJson(flowLocationJson()),
    );
    await model.refresh();
    final old = model.data;
    final retry = model.refresh();
    expect(model.data, same(old));
    expect(model.busy, true);
    pending.complete(flowReply({}, 503));
    await retry;
    expect(model.data, same(old));
    expect(model.data!.stale, true);
    expect(model.error!.statusCode, 503);
    model.dispose();
    api.close();
  });
  testWidgets(
    'point and basin selectors discard late data and never follow on selection',
    (tester) async {
      final first = Completer<http.Response>();
      final requests = <http.Request>[];
      final api = client((r) {
        requests.add(r);
        if (r.url.path.endsWith('/nong_son')) return first.future;
        if (r.url.path.endsWith('/hoi_an')) {
          return flowReply({
            ...flowForecastJson('hoi_an'),
            'stationName': 'Hội An',
          });
        }
        return flowReply({}, 404);
      });
      final repository = FlowRepository(api);
      final session = SessionController(
        api,
        AuthRepository(api),
        MemoryTokenStore(),
      );
      final follows = FlowFollowsViewModel(repository, session);
      final points = [
        FlowLocation.fromJson(flowLocationJson()),
        FlowLocation.fromJson({
          ...flowLocationJson('hoi_an'),
          'name': 'Hội An',
        }),
        FlowLocation.fromJson({
          ...flowLocationJson('kim_long', false),
          'name': 'Kim Long',
          'basinCode': 'huong',
        }),
      ];
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(),
          home: FlowDetailView(
            location: points.first,
            basinName: 'Vu Gia – Thu Bồn',
            basins: [
              FlowBasin.fromJson(flowBasinJson()),
              FlowBasin.fromJson({
                ...flowBasinJson('huong'),
                'name': 'Sông Hương',
              }),
            ],
            locations: points,
            repository: repository,
            follows: follows,
            onSignIn: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Đang tải dự báo'), findsOneWidget);
      await tester.tap(find.text('Nông Sơn'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hội An'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Dự kiến lượng nước qua Hội An'),
        findsOneWidget,
      );
      first.complete(flowReply(flowForecastJson()));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Dự kiến lượng nước qua Nông Sơn'),
        findsNothing,
      );
      await tester.tap(find.text('Vu Gia – Thu Bồn'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sông Hương'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kim Long'));
      await tester.pumpAndSettle();
      expect(find.text('Điểm này chưa hỗ trợ dự báo'), findsOneWidget);
      expect(find.text('Chọn điểm khác'), findsOneWidget);
      expect(
        find.textContaining('Dự kiến lượng nước qua Hội An'),
        findsNothing,
      );
      expect(requests.any((r) => r.url.path.endsWith('/kim_long')), false);
      expect(requests.every((r) => r.method == 'GET'), true);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      follows.dispose();
      session.dispose();
      api.close();
    },
  );
}
