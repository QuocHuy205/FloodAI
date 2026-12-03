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
import 'package:flood_ai/features/areas/models/area.dart';
import 'package:flood_ai/features/areas/view_models/area_overview_view_model.dart';
import 'package:flood_ai/features/areas/view_models/followed_areas_view_model.dart';
import 'package:flood_ai/features/areas/views/area_overview_view.dart';
import 'package:flood_ai/features/auth/models/account.dart';
import 'package:flood_ai/features/community/view_models/post_details_view_model.dart';
import 'package:flood_ai/features/community/views/widgets/post_photo.dart';
import 'package:flood_ai/shared/widgets/app_bottom_navigation.dart';
import 'support/fixtures.dart';

Map<String, Object?> published({int id = 23, int areaId = 1}) => {
  ...postJson,
  'id': id,
  'areaId': areaId,
  'title': 'Bài viết $id',
  'content': 'Nội dung đầy đủ của bài viết $id',
  'moderationStatus': 'APPROVED',
  'publishedAt': '2026-11-27T10:30:00Z',
};
Map<String, Object?> feed(List<Object?> items) => {
  'page': 1,
  'pageSize': 2,
  'hasNextPage': false,
  'items': items,
};

class Harness {
  Harness(Future<http.Response> Function(http.Request) handler) {
    dependencies = AppDependencies(
      ApiClient(
        AppConfig('http://localhost:5289'),
        transport: MockClient(handler),
      ),
      locationStore: MemoryWeatherSelectionStore(),
      store: MemoryTokenStore(),
    );
    dependencies.session.restoring = false;
    follows = FollowedAreasViewModel(
      dependencies.areas,
      dependencies.weather,
      dependencies.session,
    );
    model = AreaOverviewViewModel(
      Area.fromJson(areaJson(1)),
      dependencies.weather,
      dependencies.community,
    );
  }
  late final AppDependencies dependencies;
  late final FollowedAreasViewModel follows;
  late final AreaOverviewViewModel model;
  void dispose() {
    model.dispose();
    follows.dispose();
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
    'sections resolve independently, public feed requests two and allows descendants',
    () async {
      final pending = Completer<http.Response>();
      final h = Harness((r) async {
        expect(r.headers['Authorization'], isNull);
        if (r.url.path.endsWith('/current')) return pending.future;
        expect(r.url.path, '/api/v1/areas/1/posts');
        expect(r.url.queryParameters['pageSize'], '2');
        return jsonReply(jsonEncode(feed([published(areaId: 9)])), 200);
      });
      final loading = h.model.refresh();
      await flush();
      expect(h.model.weather.loading, true);
      expect(h.model.posts.loading, false);
      expect(h.model.posts.data!.single.areaId, 9);
      pending.complete(jsonReply('{}', 503));
      await loading;
      expect(h.model.weather.error!.statusCode, 503);
      expect(h.model.posts.error, isNull);
      h.dispose();
    },
  );

  test(
    'weather survives feed failure; retry does not refetch healthy section',
    () async {
      var fail = true, weatherCalls = 0;
      final h = Harness((r) async {
        if (r.url.path.endsWith('/current')) {
          weatherCalls++;
          return jsonReply(jsonEncode(weatherJson(1)), 200);
        }
        return fail
            ? jsonReply('{}', 503)
            : jsonReply(jsonEncode(feed([])), 200);
      });
      await h.model.refresh();
      expect(h.model.weather.data!.temperature, isNull);
      expect(h.model.posts.error, isNotNull);
      fail = false;
      await h.model.loadPosts();
      expect(h.model.posts.data, isEmpty);
      expect(weatherCalls, 1);
      h.dispose();
    },
  );

  test(
    'wrong weather area is rejected; latest retry wins and old data is labeled on failure',
    () async {
      final pending = Completer<http.Response>();
      var calls = 0;
      final h = Harness((r) async {
        if (++calls == 1) return pending.future;
        return calls == 2
            ? jsonReply(jsonEncode(weatherJson(1)), 200)
            : jsonReply(jsonEncode(weatherJson(2)), 200);
      });
      final slow = h.model.loadWeather();
      await flush();
      await h.model.loadWeather();
      final previous = h.model.weather.data;
      pending.complete(jsonReply('{}', 503));
      await slow;
      expect(h.model.weather.error, isNull);
      await h.model.loadWeather();
      expect(h.model.weather.error!.kind, ApiErrorKind.invalidResponse);
      expect(h.model.weather.data, same(previous));
      h.dispose();
    },
  );

  test('pending posts are never exposed in public preview or detail', () async {
    final h = Harness(
      (r) async => r.url.path.endsWith('/posts')
          ? jsonReply(jsonEncode(feed([postJson])), 200)
          : jsonReply(jsonEncode(postJson), 200),
    );
    await h.model.loadPosts();
    expect(h.model.posts.data, isNull);
    expect(h.model.posts.error!.kind, ApiErrorKind.invalidResponse);
    final detail = PostDetailsViewModel(23, h.dependencies.community);
    await detail.refresh();
    expect(detail.post, isNull);
    expect(detail.error, isNotNull);
    detail.dispose();
    h.dispose();
  });

  test('fresh detail clears old preview when it has been removed', () async {
    var fail = false;
    final h = Harness(
      (r) async =>
          fail ? jsonReply('{}', 404) : jsonReply(jsonEncode(published()), 200),
    );
    final detail = PostDetailsViewModel(23, h.dependencies.community);
    await detail.refresh();
    expect(detail.post!.id, 23);
    fail = true;
    await detail.refresh();
    expect(detail.post, isNull);
    expect(detail.error!.statusCode, 404);
    detail.dispose();
    h.dispose();
  });

  test('disposed overview ignores in-flight responses', () async {
    final pending = Completer<http.Response>();
    final h = Harness((r) async => pending.future);
    final loading = h.model.loadWeather();
    h.model.dispose();
    pending.complete(jsonReply(jsonEncode(weatherJson(1)), 200));
    await loading;
    expect(h.model.weather.data, isNull);
    h.follows.dispose();
    h.dependencies.dispose();
  });

  testWidgets(
    'public catalog routes overview, detail, community filter and correct Main area',
    (tester) async {
      var writes = 0;
      final h = Harness((r) async {
        if (r.method != 'GET') writes++;
        if (r.url.path.endsWith('/areas')) {
          return jsonReply(jsonEncode([areaJson(1)]), 200);
        }
        if (r.url.path.endsWith('/posts')) {
          return jsonReply(jsonEncode(feed([published()])), 200);
        }
        if (r.url.path.endsWith('/posts/23')) {
          return jsonReply(jsonEncode(published()), 200);
        }
        if (r.url.path.endsWith('/forecast')) {
          return jsonReply(jsonEncode(forecastJson(1)), 200);
        }
        return jsonReply(jsonEncode(weatherJson(1)), 200);
      });
      await tester.pumpWidget(FloodAiApp(dependencies: h.dependencies));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tab-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Khám phá khu vực'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('area-result-1')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('overview-temperature')),
        findsOneWidget,
      );
      expect(find.text('Bài viết 23'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('post-preview-23')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('post-preview-23')));
      await tester.pumpAndSettle();
      expect(find.text('Bài viết'), findsOneWidget);
      expect(
        tester
            .widget<AppBottomNavigation>(find.byType(AppBottomNavigation))
            .selectedIndex,
        2,
      );
      expect(find.text('Nội dung đầy đủ của bài viết 23'), findsOneWidget);
      expect(find.byType(AppBottomNavigation), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Xem tất cả bài viết'));
      await tester.tap(find.text('Xem tất cả bài viết'));
      await tester.pumpAndSettle();
      expect(find.text('Khu vực: Khu vực 1'), findsOneWidget);
      expect(
        tester
            .widget<AppBottomNavigation>(find.byType(AppBottomNavigation))
            .selectedIndex,
        2,
      );
      await tester.tap(find.byKey(const ValueKey('tab-1')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Xem dự báo thời tiết'));
      await tester.tap(find.text('Xem dự báo thời tiết'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('current-temperature')), findsOneWidget);
      expect(writes, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      h.dispose();
    },
  );

  testWidgets('guest follow invites sign-in; does not write', (tester) async {
    var writes = 0, invitation = 0;
    final h = Harness((r) async {
      if (r.method != 'GET') writes++;
      return r.url.path.endsWith('/posts')
          ? jsonReply(jsonEncode(feed([])), 200)
          : jsonReply(jsonEncode(weatherJson(1)), 200);
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: AreaOverviewView(
          area: Area.fromJson(areaJson(1)),
          weather: h.dependencies.weather,
          community: h.dependencies.community,
          followed: h.follows,
          onSignIn: () => invitation++,
          onWeather: (_) {},
          onCommunity: (_) {},
          onPost: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('overview-follow')));
    await tester.pumpAndSettle();
    expect(invitation, 1);
    expect(writes, 0);
    await tester.pumpWidget(const SizedBox());
    h.dispose();
  });

  testWidgets(
    'authenticated follow control shares saved list and supports undo',
    (tester) async {
      var saved = false;
      final h = Harness((r) async {
        if (r.url.path.endsWith('/me')) {
          return jsonReply(jsonEncode(accountJson), 200);
        }
        if (r.method != 'GET') {
          saved = r.method == 'PUT';
          return jsonReply('', 204);
        }
        if (r.url.path.endsWith('/followed-areas')) {
          return jsonReply(
            jsonEncode(
              saved
                  ? [
                      {...areaJson(1), 'followedAt': '2026-11-27T10:00:00Z'},
                    ]
                  : [],
            ),
            200,
          );
        }
        if (r.url.path.endsWith('/me')) {
          return jsonReply(jsonEncode(accountJson), 200);
        }
        if (r.url.path.endsWith('/posts')) {
          return jsonReply(jsonEncode(feed([])), 200);
        }
        return jsonReply(jsonEncode(weatherJson(1)), 200);
      });
      // Restore via backend profile to exercise model identity/list loading.
      h.dependencies.session.user = Account.fromJson(accountJson);
      h.dependencies.api.token = 'fixture';
      await h.dependencies.session.updateName('Tên');
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: AreaOverviewView(
            area: Area.fromJson(areaJson(1)),
            weather: h.dependencies.weather,
            community: h.dependencies.community,
            followed: h.follows,
            onSignIn: () {},
            onWeather: (_) {},
            onCommunity: (_) {},
            onPost: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('overview-follow')));
      await tester.pumpAndSettle();
      expect(saved, true);
      expect(h.follows.followedIds, {1});
      await tester.tap(find.byKey(const ValueKey('overview-follow')));
      await tester.pumpAndSettle();
      expect(saved, false);
      await tester.tap(find.text('Hoàn tác'));
      await tester.pumpAndSettle();
      expect(saved, true);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      h.dispose();
    },
  );

  testWidgets('image error and retry never hide text', (tester) async {
    var calls = 0;
    final h = Harness((r) async {
      calls++;
      return jsonReply('{}', 503);
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: Scaffold(
          body: ListView(
            children: [
              const Text('Bài vẫn đọc được'),
              PostPhoto(
                repository: h.dependencies.community,
                postId: 23,
                mediaId: 1,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Chưa tải được ảnh'), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text('Bài vẫn đọc được'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    h.dispose();
  });

  testWidgets('invalid image bytes fit a thumbnail with large text', (
    tester,
  ) async {
    final h = Harness((r) async => http.Response.bytes([1, 2, 3], 200));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: SizedBox(
              width: 300,
              child: PostPhoto(
                repository: h.dependencies.community,
                postId: 23,
                mediaId: 1,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Ảnh không hợp lệ. Tải lại ảnh'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    h.dispose();
  });

  for (final size in [
    const Size(390, 844),
    const Size(320, 640),
    const Size(768, 1024),
  ]) {
    testWidgets(
      'long area names and large text scroll above navigation at $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final h = Harness(
          (r) async => r.url.path.endsWith('/posts')
              ? jsonReply(
                  jsonEncode(feed([published(), published(id: 24)])),
                  200,
                )
              : jsonReply(jsonEncode(weatherJson(1)), 200),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: Scaffold(
              bottomNavigationBar: AppBottomNavigation(
                selectedIndex: 1,
                onSelected: (_) {},
              ),
              body: AreaOverviewView(
                area: Area.fromJson({
                  ...areaJson(1),
                  'name': 'Tên khu vực rất dài cần hiển thị đầy đủ',
                }),
                weather: h.dependencies.weather,
                community: h.dependencies.community,
                followed: h.follows,
                onSignIn: () {},
                onWeather: (_) {},
                onCommunity: (_) {},
                onPost: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Xem tất cả bài viết'),
          300,
          maxScrolls: 40,
        );
        await tester.pumpAndSettle();
        final button = tester.getRect(find.text('Xem tất cả bài viết'));
        final bar = tester.getRect(find.byType(AppBottomNavigation));
        expect(button.bottom, lessThanOrEqualTo(bar.top));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        h.dispose();
      },
    );
  }
}
