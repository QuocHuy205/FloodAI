import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flood_ai/core/location/device_location.dart';
import 'package:flood_ai/core/config/app_config.dart';
import 'package:flood_ai/core/network/api_client.dart';
import 'package:flood_ai/features/areas/models/area.dart';
import 'package:flood_ai/features/areas/repositories/areas_repository.dart';
import 'package:flood_ai/features/weather/repositories/weather_repository.dart';
import 'package:flood_ai/features/weather/repositories/weather_selection_store.dart';
import 'package:flood_ai/features/weather/view_models/weather_location_view_model.dart';
import 'package:flood_ai/features/weather/view_models/weather_view_model.dart';
import 'package:flood_ai/features/weather/views/weather_view.dart';
import 'support/fixtures.dart';
import 'support/flow_fixtures.dart' show flowReply;

class FakeLocation implements DeviceLocationSource {
  final permissions = <bool>[];
  LocationFailure? failure;
  Completer<DevicePosition>? pending;
  int settings = 0;
  @override
  Future<DevicePosition> current({required bool requestPermission}) async {
    permissions.add(requestPermission);
    if (failure != null) throw failure!;
    return pending == null
        ? const DevicePosition(16.06778, 108.22083, 30)
        : pending!.future;
  }

  @override
  Future<void> openPermissionSettings() async {
    settings++;
  }

  @override
  Future<void> openLocationSettings() async {
    settings++;
  }
}

class Harness {
  Harness({this.resolve, WeatherSelectionStore? selection}) {
    store = selection ?? MemoryWeatherSelectionStore();
    api = ApiClient(
      AppConfig('http://localhost:5291'),
      transport: MockClient((r) async {
        requests.add(r);
        if (r.url.path.endsWith('resolve-location')) {
          expect(r.url.queryParameters.keys.toSet(), {
            'latitude',
            'longitude',
            'accuracyMeters',
          });
          return resolve == null
              ? flowReply({
                  'status': 'MATCHED',
                  'area': areaJson(1),
                  'source': 'OCHA/HDX',
                })
              : resolve!(r);
        }
        if (r.url.path.endsWith('/areas')) {
          final id = r.url.queryParameters['search'] == 'area_2' ? 2 : 1;
          return flowReply([areaJson(id)]);
        }
        final id = int.parse(r.url.queryParameters['areaId']!);
        return flowReply(
          r.url.path.endsWith('current') ? weatherJson(id) : forecastJson(id),
        );
      }),
    );
    areas = AreasRepository(api);
    weather = WeatherViewModel(WeatherRepository(api));
    vm = WeatherLocationViewModel(weather, areas, device, store);
  }
  final FutureOr<http.Response> Function(http.Request)? resolve;
  final requests = <http.Request>[];
  final device = FakeLocation();
  late final WeatherSelectionStore store;
  late final ApiClient api;
  late final AreasRepository areas;
  late final WeatherViewModel weather;
  late final WeatherLocationViewModel vm;
  void dispose() {
    vm.dispose();
    weather.dispose();
    api.close();
  }
}

class SlowStore implements WeatherSelectionStore {
  final gate = Completer<void>();
  WeatherSelection? value;
  @override
  Future<WeatherSelection?> read() async => value;
  @override
  Future<void> write(WeatherSelection selection) async {
    if (selection.automatic) await gate.future;
    value = selection;
  }
}

void main() {
  test('first launch asks for neither location nor permission', () async {
    final h = Harness();
    addTearDown(h.dispose);
    await h.vm.restore();
    expect(h.device.permissions, isEmpty);
    expect(h.requests, isEmpty);
    expect(h.weather.area, isNull);
  });
  test(
    'explicit opt-in resolves area then loads weather, without following',
    () async {
      final h = Harness();
      addTearDown(h.dispose);
      await h.vm.useCurrent();
      expect(h.device.permissions, [true]);
      expect(h.weather.area!.id, 1);
      expect(h.weather.current!.areaId, 1);
      expect(h.requests.every((r) => r.method == 'GET'), true);
      expect((h.store as MemoryWeatherSelectionStore).value!.automatic, true);
      expect(h.vm.source, 'OCHA/HDX');
    },
  );
  test(
    'automatic restore and immediate resume do not request permission again',
    () async {
      final store = MemoryWeatherSelectionStore()
        ..value = const WeatherSelection.device();
      final h = Harness(selection: store);
      addTearDown(h.dispose);
      await h.vm.restore();
      await h.vm.resumed();
      expect(h.device.permissions, [false]);
      expect(h.weather.area!.id, 1);
    },
  );
  test(
    'saved manual area is revalidated and never replaced by GPS on resume',
    () async {
      final store = MemoryWeatherSelectionStore()
        ..value = const WeatherSelection.manual('area_2');
      final h = Harness(selection: store);
      addTearDown(h.dispose);
      await h.vm.restore();
      await h.vm.resumed();
      expect(h.weather.area!.id, 2);
      expect(h.device.permissions, isEmpty);
    },
  );
  test('manual selection defeats a late GPS fix', () async {
    final h = Harness();
    addTearDown(h.dispose);
    h.device.pending = Completer();
    final gps = h.vm.useCurrent();
    await Future<void>.delayed(Duration.zero);
    await h.vm.selectManual(Area.fromJson(areaJson(2)));
    h.device.pending!.complete(const DevicePosition(16, 108, 30));
    await gps;
    expect(h.weather.area!.id, 2);
    expect(h.weather.current!.areaId, 2);
    expect(h.vm.automatic, false);
    expect(
      h.requests.any((r) => r.url.path.endsWith('resolve-location')),
      false,
    );
  });

  test(
    'widget selection preserves the saved area during restore and resume',
    () async {
      final store = MemoryWeatherSelectionStore()
        ..value = const WeatherSelection.manual('area_2');
      final h = Harness(selection: store);
      addTearDown(h.dispose);

      final restoring = h.vm.restore();
      await h.vm.selectTemporary(Area.fromJson(areaJson(1)));
      await restoring;
      await h.vm.resumed();

      expect(h.weather.area!.id, 1);
      expect(h.weather.current!.areaId, 1);
      expect(store.value!.areaCode, 'area_2');
      expect(h.device.permissions, isEmpty);
    },
  );
  test('manual selection defeats a late backend resolution', () async {
    final response = Completer<http.Response>();
    final h = Harness(resolve: (_) => response.future);
    addTearDown(h.dispose);
    final gps = h.vm.useCurrent();
    await Future<void>.delayed(Duration.zero);
    await h.vm.selectManual(Area.fromJson(areaJson(2)));
    response.complete(
      flowReply({
        'status': 'MATCHED',
        'area': areaJson(1),
        'source': 'OCHA/HDX',
      }),
    );
    await gps;
    expect(h.weather.area!.id, 2);
    expect(h.weather.current!.areaId, 2);
  });
  test(
    'serialized settings keep newest choice when an old write is slow',
    () async {
      final store = SlowStore();
      final h = Harness(selection: store);
      addTearDown(h.dispose);
      final gps = h.vm.useCurrent();
      await Future<void>.delayed(Duration.zero);
      final manual = h.vm.selectManual(Area.fromJson(areaJson(2)));
      store.gate.complete();
      await Future.wait([gps, manual]);
      expect(store.value!.automatic, false);
      expect(store.value!.areaCode, 'area_2');
      expect(h.device.permissions, isEmpty);
    },
  );
  test(
    'denied, disabled and timeout preserve manual fallback, no fake area',
    () async {
      for (final issue in [
        LocationIssue.denied,
        LocationIssue.deniedForever,
        LocationIssue.disabled,
        LocationIssue.timeout,
      ]) {
        final h = Harness();
        h.device.failure = LocationFailure(issue, 'Không có vị trí');
        await h.vm.useCurrent();
        expect(h.vm.issue, issue);
        expect(h.weather.area, isNull);
        expect(h.requests, isEmpty);
        await h.vm.selectManual(Area.fromJson(areaJson(2)));
        expect(h.weather.current!.areaId, 2);
        h.dispose();
      }
    },
  );
  test(
    'ambiguous, uncovered and unavailable never select a nearest area',
    () async {
      for (final status in [
        'AMBIGUOUS',
        'OUTSIDE_COVERAGE',
        'AREA_UNAVAILABLE',
      ]) {
        final h = Harness(
          resolve: (_) =>
              flowReply({'status': status, 'area': null, 'source': 'OCHA/HDX'}),
        );
        await h.vm.useCurrent();
        expect(h.weather.area, isNull);
        expect(h.vm.message, isNotNull);
        expect(h.requests.length, 1);
        h.dispose();
      }
    },
  );
  test(
    'server failure is retryable and does not retain old-area data',
    () async {
      var fail = true;
      final h = Harness(
        resolve: (_) => fail
            ? flowReply({}, 503)
            : flowReply({
                'status': 'MATCHED',
                'area': areaJson(1),
                'source': 'OCHA/HDX',
              }),
      );
      addTearDown(h.dispose);
      await h.vm.selectManual(Area.fromJson(areaJson(2)));
      await h.vm.useCurrent();
      expect(h.weather.current, isNull);
      expect(h.weather.area, isNull);
      expect(h.vm.message, isNotNull);
      fail = false;
      await h.vm.useCurrent();
      expect(h.weather.current!.areaId, 1);
    },
  );
  testWidgets('location error keeps manual action reachable with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final h = Harness();
    h.device.failure = const LocationFailure(
      LocationIssue.disabled,
      'Vị trí đang tắt',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: WeatherView(model: h.weather, areas: h.areas, location: h.vm),
      ),
    );
    expect(h.device.permissions, isEmpty);
    await tester.ensureVisible(
      find.byKey(const ValueKey('use-device-location')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('use-device-location')));
    await tester.pumpAndSettle();
    expect(find.text('Vị trí đang tắt'), findsOneWidget);
    expect(find.text('Chọn thủ công'), findsOneWidget);
    await tester.ensureVisible(find.text('Mở cài đặt'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mở cài đặt'));
    await tester.pumpAndSettle();
    expect(h.device.settings, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    h.dispose();
  });
}
