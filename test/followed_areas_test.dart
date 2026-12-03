import 'package:flood_ai/features/weather/repositories/weather_selection_store.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flood_ai/app/app.dart';
import 'package:flood_ai/app/app_dependencies.dart';
import 'package:flood_ai/core/config/app_config.dart';
import 'package:flood_ai/core/network/api_client.dart';
import 'package:flood_ai/core/network/api_exception.dart';
import 'package:flood_ai/core/theme/app_theme.dart';
import 'package:flood_ai/features/auth/models/account.dart';
import 'package:flood_ai/features/areas/view_models/followed_areas_view_model.dart';
import 'package:flood_ai/features/areas/views/followed_areas_view.dart';
import 'package:flood_ai/shared/widgets/app_bottom_navigation.dart';
import 'support/fixtures.dart';

Map<String, Object?> followed(int id) => {
  ...(areaJson(id)
    ..remove('weatherLatitude')
    ..remove('weatherLongitude')),
  'followedAt': '2026-11-27T10:00:00Z',
};

class Harness {
  Harness(
    Future<http.Response> Function(http.Request) handler, {
    bool guest = false,
  }) {
    dependencies = AppDependencies(
      ApiClient(
        AppConfig('http://localhost:5289'),
        transport: MockClient(handler),
      ),
      locationStore: MemoryWeatherSelectionStore(),
      store: MemoryTokenStore(),
    );
    dependencies.session.restoring = false;
    if (!guest) {
      dependencies.session.user = Account.fromJson(accountJson);
      dependencies.api.token = 'test-session';
    }
    model = FollowedAreasViewModel(
      dependencies.areas,
      dependencies.weather,
      dependencies.session,
    );
  }
  late final AppDependencies dependencies;
  late final FollowedAreasViewModel model;
  void dispose() {
    model.dispose();
    dependencies.dispose();
  }
}

Future<void> flush() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test(
    'guest skips private API and restored session loads without generation change',
    () async {
      var privateCalls = 0;
      final store = MemoryTokenStore();
      final dependencies = AppDependencies(
        ApiClient(
          AppConfig('http://localhost:5289'),
          transport: MockClient((r) async {
            if (r.url.path.endsWith('/followed-areas')) {
              privateCalls++;
              return jsonReply('[]', 200);
            }
            return jsonReply(jsonEncode(accountJson), 200);
          }),
        ),
        locationStore: MemoryWeatherSelectionStore(),
        store: store,
      );
      final model = FollowedAreasViewModel(
        dependencies.areas,
        dependencies.weather,
        dependencies.session,
      );
      await dependencies.session.restore();
      await flush();
      expect(privateCalls, 0);
      store.value = 'test-session';
      await dependencies.session.restore();
      await flush();
      expect(dependencies.session.generation, 0);
      expect(privateCalls, 1);
      model.dispose();
      dependencies.dispose();
    },
  );

  test(
    'follow contract preserves date, nullable weather, and independent errors',
    () async {
      var fail = true;
      final h = Harness((r) async {
        if (r.url.path.endsWith('/followed-areas')) {
          expect(r.headers['Authorization'], 'Bearer test-session');
          return jsonReply(jsonEncode([followed(1), followed(2)]), 200);
        }
        expect(r.headers['Authorization'], isNull);
        final id = int.parse(r.url.queryParameters['areaId']!);
        return id == 2 && fail
            ? jsonReply('{}', 422)
            : jsonReply(jsonEncode(weatherJson(id)), 200);
      });
      await flush();
      expect(h.model.rows.length, 2);
      expect(h.model.rows[0].follow.followedAt, DateTime.utc(2026, 11, 27, 10));
      expect(h.model.rows[0].weather!.temperature, isNull);
      expect(h.model.rows[1].error!.statusCode, 422);
      expect(h.model.error, isNull);
      fail = false;
      await h.model.retryWeather(h.model.rows[1]);
      expect(h.model.rows[1].weather!.areaId, 2);
      expect(h.model.rows[1].error, isNull);
      h.dispose();
    },
  );

  test(
    'follow uses PUT204, prevents duplicate writes; remove and undo use backend',
    () async {
      final saved = <int>{};
      final writes = <String>[];
      final h = Harness((r) async {
        if (r.method != 'GET') {
          writes.add(r.method);
          final id = int.parse(r.url.pathSegments.last);
          if (r.method == 'PUT') {
            saved.add(id);
          } else {
            saved.remove(id);
          }
          return jsonReply('', 204);
        }
        if (r.url.path.endsWith('/followed-areas')) {
          return jsonReply(jsonEncode(saved.map(followed).toList()), 200);
        }
        return jsonReply(jsonEncode(weatherJson(1)), 200);
      });
      await flush();
      expect(await h.model.follow(1), true);
      expect(await h.model.follow(1), false);
      expect(h.model.rows.single.follow.area.id, 1);
      final undo = h.model.undoFor(1);
      expect(await h.model.unfollow(1), true);
      expect(h.model.rows, isEmpty);
      expect(await undo(), true);
      expect(h.model.followedIds, {1});
      expect(writes, ['PUT', 'DELETE', 'PUT']);
      await flush();
      h.dispose();
    },
  );

  test(
    'successful write with failed reload is not retried as another write',
    () async {
      var put = false, gets = 0, puts = 0;
      final h = Harness((r) async {
        if (r.method == 'PUT') {
          put = true;
          puts++;
          return jsonReply('', 204);
        }
        gets++;
        return put ? jsonReply('{}', 503) : jsonReply('[]', 200);
      });
      await flush();
      expect(await h.model.follow(1), true);
      expect(h.model.error!.kind, ApiErrorKind.unavailable);
      expect(h.model.followedIds, {1});
      expect(await h.model.follow(1), false);
      await h.model.refresh();
      expect(puts, 1);
      expect(gets, 3);
      h.dispose();
    },
  );

  test('failed remove keeps row, shows error and permits retry', () async {
    var fail = true;
    final h = Harness((r) async {
      if (r.method == 'DELETE') return jsonReply('', fail ? 503 : 204);
      if (r.url.path.endsWith('/followed-areas')) {
        return jsonReply(jsonEncode([followed(1)]), 200);
      }
      return jsonReply(jsonEncode(weatherJson(1)), 200);
    });
    await flush();
    expect(await h.model.unfollow(1), false);
    expect(h.model.rows.length, 1);
    expect(h.model.mutationError, isNotNull);
    fail = false;
    expect(await h.model.unfollow(1), true);
    await flush();
    h.dispose();
  });

  test(
    'out-of-order lists, mismatched weather and logout cannot leak old rows or undo',
    () async {
      final pending = Completer<http.Response>();
      var lists = 0, writes = 0;
      final h = Harness((r) async {
        if (r.method != 'GET') {
          writes++;
          return jsonReply('', 204);
        }
        if (r.url.path.endsWith('/followed-areas')) {
          if (++lists == 2) return pending.future;
          return jsonReply(jsonEncode([followed(lists == 1 ? 1 : 2)]), 200);
        }
        return jsonReply(jsonEncode(weatherJson(99)), 200);
      });
      await flush();
      expect(h.model.rows.single.error!.kind, ApiErrorKind.invalidResponse);
      final slow = h.model.refresh();
      await flush();
      await h.model.refresh();
      await flush();
      pending.complete(jsonReply(jsonEncode([followed(1)]), 200));
      await slow;
      expect(h.model.rows.single.follow.area.id, 2);
      final undo = h.model.undoFor(2);
      await h.dependencies.session.clear();
      expect(h.model.rows, isEmpty);
      expect(await undo(), false);
      expect(writes, 0);
      h.dispose();
    },
  );

  test(
    '401 clears private list and old weather completions are ignored',
    () async {
      final weather = Completer<http.Response>();
      var unauthorized = false;
      final h = Harness((r) async {
        if (r.url.path.endsWith('/followed-areas')) {
          return unauthorized
              ? jsonReply('{}', 401)
              : jsonReply(jsonEncode([followed(1)]), 200);
        }
        return weather.future;
      });
      await flush();
      expect(h.model.rows.length, 1);
      unauthorized = true;
      await h.model.refresh();
      weather.complete(jsonReply(jsonEncode(weatherJson(1)), 200));
      await flush();
      expect(h.model.signedIn, false);
      expect(h.model.rows, isEmpty);
      h.dispose();
    },
  );

  test(
    'failed refresh settles rows whose older weather request was invalidated',
    () async {
      final weather = Completer<http.Response>();
      var lists = 0;
      final h = Harness((r) async {
        if (r.url.path.endsWith('/followed-areas')) {
          return ++lists == 1
              ? jsonReply(jsonEncode([followed(1)]), 200)
              : jsonReply('{}', 503);
        }
        return weather.future;
      });
      await flush();
      expect(h.model.rows.single.loading, true);
      await h.model.refresh();
      expect(h.model.loading, false);
      expect(h.model.rows.single.loading, false);
      expect(h.model.error, isNotNull);
      weather.complete(jsonReply(jsonEncode(weatherJson(1)), 200));
      await flush();
      expect(h.model.rows.single.weather, isNull);
      h.dispose();
    },
  );

  test(
    'provider requests are bounded at four and dispose ignores responses',
    () async {
      final pending = <Completer<http.Response>>[];
      final h = Harness((r) async {
        if (r.url.path.endsWith('/followed-areas')) {
          return jsonReply(
            jsonEncode(List.generate(9, (i) => followed(i + 1))),
            200,
          );
        }
        final c = Completer<http.Response>();
        pending.add(c);
        return c.future;
      });
      await flush();
      expect(pending.length, 4);
      h.model.dispose();
      for (final c in pending) {
        c.complete(jsonReply('{}', 503));
      }
      await flush();
      expect(pending.length, 4);
      h.dependencies.dispose();
    },
  );

  testWidgets('guest sign-in covers the shell and returns to the same tab', (
    tester,
  ) async {
    var privateCalls = 0;
    final h = Harness((r) async {
      if (r.url.path.contains('/me/')) privateCalls++;
      return jsonReply(jsonEncode([areaJson(1)]), 200);
    }, guest: true);
    await tester.pumpWidget(FloodAiApp(dependencies: h.dependencies));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tab-1')));
    await tester.pumpAndSettle();
    expect(find.text('Đăng nhập để lưu khu vực'), findsOneWidget);
    expect(privateCalls, 0);
    await tester.tap(find.text('Đăng nhập').first);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('auth-heading')), findsOneWidget);
    expect(find.byType(AppBottomNavigation), findsNothing);
    await tester.tap(find.byKey(const ValueKey('auth-guest')));
    await tester.pumpAndSettle();
    expect(find.text('Đăng nhập để lưu khu vực'), findsOneWidget);
    expect(find.byType(AppBottomNavigation), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    h.dispose();
  });

  testWidgets('save picker, remove, undo and detail keep a single shell', (
    tester,
  ) async {
    var saved = false;
    final h = Harness((r) async {
      if (r.method != 'GET') {
        saved = r.method == 'PUT';
        return jsonReply('', 204);
      }
      if (r.url.path.endsWith('/followed-areas')) {
        return jsonReply(jsonEncode(saved ? [followed(1)] : []), 200);
      }
      if (r.url.path.endsWith('/areas')) {
        return jsonReply(jsonEncode([areaJson(1)]), 200);
      }
      return jsonReply(jsonEncode(weatherJson(1)), 200);
    });
    await tester.pumpWidget(FloodAiApp(dependencies: h.dependencies));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tab-1')));
    await tester.pumpAndSettle();
    expect(find.text('Bạn chưa theo dõi khu vực nào'), findsOneWidget);
    await tester.tap(find.text('Thêm khu vực'));
    await tester.pumpAndSettle();
    expect(find.text('Chọn khu vực muốn theo dõi'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('area-result-1')));
    await tester.pumpAndSettle();
    expect(saved, true);
    expect(
      find.textContaining('— · Chưa có thông tin thời tiết'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Tùy chọn cho Khu vực 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bỏ theo dõi'));
    await tester.pumpAndSettle();
    expect(saved, false);
    await tester.tap(find.text('Hoàn tác'));
    await tester.pumpAndSettle();
    expect(saved, true);
    await tester.tap(find.byKey(const ValueKey('followed-area-1')));
    await tester.pumpAndSettle();
    expect(find.text('Cộng đồng tại khu vực'), findsOneWidget);
    expect(find.byType(AppBottomNavigation), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    h.dispose();
  });

  for (final size in [
    const Size(390, 844),
    const Size(320, 640),
    const Size(768, 1024),
  ]) {
    testWidgets('long names, scrolling and large text fit $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final h = Harness((r) async {
        if (r.url.path.endsWith('/followed-areas')) {
          return jsonReply(
            jsonEncode([
              for (var i = 1; i <= 6; i++)
                {
                  ...followed(i),
                  'name': 'Khu vực có tên dài cần xuống dòng số $i',
                },
            ]),
            200,
          );
        }
        final id = int.parse(r.url.queryParameters['areaId']!);
        return jsonReply(
          jsonEncode({
            ...weatherJson(id),
            'temperatureC': 24,
            'weatherCode': 3,
          }),
          200,
        );
      });
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: FollowedAreasView(
            model: h.model,
            repository: h.dependencies.areas,
            onSignIn: () {},
            onOpenArea: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('số 6'),
        300,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('followed-areas-scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
        maxScrolls: 40,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      h.dispose();
    });
  }
}
