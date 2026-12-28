import 'package:flood_ai/features/weather/repositories/weather_selection_store.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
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
import 'package:flood_ai/features/community/models/community.dart';
import 'package:flood_ai/features/community/services/gallery_image_selector.dart';
import 'package:flood_ai/features/community/view_models/community_view_model.dart';
import 'package:flood_ai/features/community/view_models/post_composer_view_model.dart';
import 'package:flood_ai/features/community/view_models/report_view_model.dart';
import 'package:flood_ai/features/community/views/community_view.dart';
import 'package:flood_ai/shared/widgets/app_bottom_navigation.dart';
import 'support/fixtures.dart';

Map<String, Object?> post(
  int id, {
  String type = 'FLOOD_REPORT',
  int area = 1,
}) => {
  ...postJson,
  'id': id,
  'areaId': area,
  'title': 'Bài viết $id',
  'postType': type,
  'moderationStatus': 'APPROVED',
  'publishedAt': '2026-11-27T10:30:00Z',
};
http.Response page(List<Object?> items, {int page = 1, bool next = false}) =>
    jsonReply(
      jsonEncode({
        'page': page,
        'pageSize': 20,
        'hasNextPage': next,
        'items': items,
      }),
      200,
    );
Future<void> flush() async {
  for (var i = 0; i < 8; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

class FakeGallery extends GalleryImageSelector {
  @override
  Future<List<UploadImage>> pick() async => [
    UploadImage('test.png', Uint8List.fromList([137, 80, 78, 71])),
  ];
}

class Harness {
  Harness(
    Future<http.Response> Function(http.Request) handler, {
    bool signedIn = false,
  }) {
    dependencies = AppDependencies(
      ApiClient(
        AppConfig('http://localhost:5289'),
        transport: MockClient(handler),
      ),
      locationStore: MemoryWeatherSelectionStore(),
      store: MemoryTokenStore(),
      gallery: FakeGallery(),
    );
    dependencies.session.restoring = false;
    if (signedIn) {
      dependencies.session.user = Account.fromJson(accountJson);
      dependencies.api.token = 'fixture';
    }
    model = CommunityViewModel(dependencies.community);
  }
  late final AppDependencies dependencies;
  late final CommunityViewModel model;
  void dispose() {
    model.dispose();
    dependencies.dispose();
  }
}

final input = PostInput(
  areaId: 1,
  title: 'Tiêu đề',
  content: 'Nội dung',
  type: PostType.floodReport,
  observedAt: DateTime.utc(2026, 11, 27, 10),
);

void main() {
  test(
    'Web feed reuses nearby image requests until refresh or eviction',
    () async {
      var calls = 0;
      final h = Harness((request) async {
        if (!request.url.path.contains('/media/')) return page([]);
        calls++;
        return http.Response.bytes([calls], 200);
      });
      addTearDown(h.dispose);
      final feed = h.model;
      await feed.select(1);
      final first = await Future.wait([feed.preview(1, 1), feed.preview(1, 1)]);
      expect(first.first, same(first.last));
      expect(await feed.preview(1, 1), same(first.first));
      expect(calls, 1);
      for (var i = 2; i <= 7; i++) {
        await feed.preview(i, 1);
      }
      await feed.preview(1, 1);
      expect(calls, 8);
      await feed.refresh();
      await feed.preview(1, 1);
      expect(calls, 9);
      await feed.select(2);
      await feed.preview(1, 1);
      expect(calls, 10);
    },
  );

  test('Web feed does not cache failed or oversized image responses', () async {
    var count = 0;
    final h = Harness((_) async {
      if (++count == 1) return jsonReply('{}', 503);
      return http.Response.bytes(Uint8List(2 * 1024 * 1024 + 1), 200);
    });
    addTearDown(h.dispose);
    await expectLater(h.model.preview(1, 1), throwsA(isA<ApiException>()));
    await h.model.preview(1, 1);
    await h.model.preview(1, 1);
    expect(count, 3);
  });

  test(
    'filter before location updates UI state and is passed to the first request',
    () async {
      var calls = 0, notifications = 0;
      final h = Harness((r) async {
        calls++;
        expect(r.url.queryParameters['type'], 'WEATHER_UPDATE');
        return page([post(23, type: 'WEATHER_UPDATE')]);
      });
      h.model.addListener(() => notifications++);
      await h.model.filter(PostType.weatherUpdate);
      expect(calls, 0);
      expect(notifications, 1);
      await h.model.select(1, name: 'Một', initialType: h.model.type);
      expect(calls, 1);
      expect(h.model.posts.single.type, 'WEATHER_UPDATE');
      h.dispose();
    },
  );

  test(
    'area/filter changes clear old rows and late requests cannot overwrite new filters',
    () async {
      final old = Completer<http.Response>();
      var calls = 0;
      final h = Harness((r) async {
        expect(r.headers['Authorization'], isNull);
        if (++calls == 1) return old.future;
        return page([
          post(
            2,
            type: r.url.queryParameters['type'] ?? 'FLOOD_REPORT',
            area: 2,
          ),
        ]);
      });
      final pending = h.model.select(1, name: 'Một');
      await flush();
      await h.model.select(2, name: 'Hai');
      final changing = h.model.filter(PostType.weatherUpdate);
      expect(h.model.posts, isEmpty);
      await changing;
      old.complete(page([post(1)]));
      await pending;
      expect(h.model.areaId, 2);
      expect(h.model.type, PostType.weatherUpdate);
      expect(h.model.posts.single.type, 'WEATHER_UPDATE');
      h.dispose();
    },
  );
  test(
    'page retry keeps rows, retries same number, deduplicates and respects hasNextPage',
    () async {
      final requests = <int>[];
      var fail = true;
      final h = Harness((r) async {
        final requested = int.parse(r.url.queryParameters['page']!);
        requests.add(requested);
        if (requested == 1) return page([post(1)], next: true);
        if (fail) {
          fail = false;
          return jsonReply('{}', 503);
        }
        return page([post(1), post(2)], page: 2);
      });
      await h.model.select(1);
      await h.model.next();
      expect(h.model.posts.length, 1);
      expect(h.model.pageError, isNotNull);
      expect(h.model.error, isNull);
      await h.model.next();
      await h.model.next();
      expect(requests, [1, 2, 2]);
      expect(h.model.posts.map((p) => p.id), [1, 2]);
      expect(h.model.hasNextPage, false);
      h.dispose();
    },
  );
  test(
    'refresh failure retains visible rows; filter mismatch and pending posts are rejected',
    () async {
      var fail = false;
      final h = Harness(
        (r) async => fail ? jsonReply('{}', 503) : page([post(1)]),
      );
      await h.model.select(1);
      fail = true;
      await h.model.refresh();
      expect(h.model.posts.length, 1);
      expect(h.model.error, isNotNull);
      fail = false;
      await h.model.filter(PostType.weatherUpdate);
      expect(h.model.posts, isEmpty);
      expect(h.model.error!.kind, ApiErrorKind.invalidResponse);
      h.dispose();
      final pending = Harness((r) async => page([postJson]));
      await pending.model.select(1);
      expect(pending.model.posts, isEmpty);
      expect(pending.model.error, isNotNull);
      pending.dispose();
    },
  );
  test(
    'pagination in flight is ignored after selecting another area',
    () async {
      final pending = Completer<http.Response>();
      var calls = 0;
      final h = Harness((r) async {
        if (++calls == 2) return pending.future;
        return page([post(calls, area: calls == 1 ? 1 : 2)], next: true);
      });
      await h.model.select(1);
      final next = h.model.next();
      await flush();
      await h.model.select(2);
      pending.complete(page([post(9)], page: 2));
      await next;
      expect(h.model.posts.single.id, 3);
      expect(h.model.areaId, 2);
      expect(h.model.page, 1);
      h.dispose();
    },
  );
  test(
    'dispose stops late loads and repeated next does not issue duplicate requests',
    () async {
      final pending = Completer<http.Response>();
      var calls = 0;
      final h = Harness(
        (r) async =>
            ++calls == 1 ? page([post(1)], next: true) : pending.future,
      );
      await h.model.select(1);
      final next = h.model.next();
      await h.model.next();
      await flush();
      expect(calls, 2);
      h.model.dispose();
      pending.complete(page([post(2)], page: 2));
      await next;
      expect(h.model.posts.length, 1);
      h.dependencies.dispose();
    },
  );
  test(
    'report serializes writes and preserves feed; ambiguous failure blocks duplicate submit',
    () async {
      final pending = Completer<http.Response>();
      var writes = 0;
      final h = Harness((r) async {
        writes++;
        return pending.future;
      }, signedIn: true);
      final vm = ReportViewModel(23, h.dependencies.community, () => true);
      final sent = vm.submit('Lý do');
      await vm.submit('Lý do');
      await flush();
      expect(writes, 1);
      pending.complete(jsonReply('{}', 503));
      await sent;
      await vm.submit('Lý do');
      expect(vm.uncertain, true);
      expect(writes, 1);
      vm.dispose();
      h.dispose();
    },
  );
  test(
    'report refuses stale owner before writing and allows validation retry',
    () async {
      var current = false, writes = 0;
      final h = Harness((r) async {
        writes++;
        return jsonReply('{}', writes == 1 ? 400 : 201);
      }, signedIn: true);
      final vm = ReportViewModel(23, h.dependencies.community, () => current);
      await vm.submit('Lý do');
      expect(writes, 0);
      current = true;
      await vm.submit('Lý do');
      expect(vm.uncertain, false);
      await vm.submit('Lý do');
      expect(vm.sent, true);
      expect(writes, 2);
      vm.dispose();
      h.dispose();
    },
  );
  for (final duringUpload in [false, true]) {
    test(
      'ambiguous ${duringUpload ? 'upload' : 'creation'} is never sent a second time',
      () async {
        var creates = 0, uploads = 0;
        final h = Harness((r) async {
          if (r.url.path.endsWith('/posts')) {
            creates++;
            return duringUpload
                ? jsonReply(jsonEncode(postJson), 201)
                : jsonReply('{}', 503);
          }
          uploads++;
          return jsonReply('{}', 503);
        }, signedIn: true);
        final vm = PostComposerViewModel(h.dependencies.community);
        final photos = [
          UploadImage('test.png', Uint8List.fromList([137, 80, 78, 71])),
        ];
        await vm.submit(input, photos);
        await vm.submit(input, photos);
        expect(creates, 1);
        expect(uploads, duringUpload ? 1 : 0);
        expect(vm.uncertain, true);
        vm.dispose();
        h.dispose();
      },
    );
  }
  test(
    'logout or disposal after creation cannot upload photos with a new owner',
    () async {
      final pending = Completer<http.Response>();
      var uploads = 0, current = true;
      final h = Harness((r) async {
        if (r.url.path.endsWith('/posts')) return pending.future;
        uploads++;
        return jsonReply('{}', 201);
      }, signedIn: true);
      final vm = PostComposerViewModel(
        h.dependencies.community,
        ownerIsCurrent: () => current,
      );
      final sending = vm.submit(input, [UploadImage('test.png', Uint8List(4))]);
      await flush();
      current = false;
      pending.complete(jsonReply(jsonEncode(postJson), 201));
      await sending;
      expect(uploads, 0);
      expect(vm.createdPost, isNull);
      vm.dispose();
      h.dispose();
    },
  );

  testWidgets(
    'guest can select public area, filter and receives sign-in on posting',
    (tester) async {
      var writes = 0;
      final h = Harness((r) async {
        if (r.method != 'GET') writes++;
        if (r.url.path.endsWith('/areas')) {
          return jsonReply(jsonEncode([areaJson(1)]), 200);
        }
        return page([]);
      });
      await tester.pumpWidget(FloodAiApp(dependencies: h.dependencies));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tab-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('community-area')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('area-result-1')));
      await tester.pumpAndSettle();
      expect(find.text('Chưa có bài viết công khai'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('community-type-FLOOD_REPORT')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Chưa có bài viết phù hợp'), findsOneWidget);
      await tester.tap(find.text('Đăng bài'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('auth-heading')), findsOneWidget);
      expect(find.byType(AppBottomNavigation), findsNothing);
      await tester.tap(find.byKey(const ValueKey('auth-guest')));
      await tester.pumpAndSettle();
      expect(find.text('Chưa có bài viết phù hợp'), findsOneWidget);
      expect(writes, 0);
      await tester.pumpWidget(const SizedBox());
      h.dispose();
    },
  );

  testWidgets('report success keeps public row and returns to a single shell', (
    tester,
  ) async {
    var reports = 0;
    final h = Harness((r) async {
      if (r.url.path.endsWith('/followed-areas')) return jsonReply('[]', 200);
      if (r.url.path.endsWith('/content-reports')) {
        reports++;
        expect(jsonDecode(r.body)['postId'], 23);
        return jsonReply('{"id":1,"status":"PENDING"}', 201);
      }
      return page([post(23)]);
    }, signedIn: true);
    await h.model.select(1, name: 'Một');
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: CommunityView(
          model: h.model,
          areas: h.dependencies.areas,
          repository: h.dependencies.community,
          session: h.dependencies.session,
          onSignIn: () {},
          onCompose: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tùy chọn bài viết 23'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Báo cáo bài viết'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('report-reason')),
      'Nội dung cần xem xét',
    );
    await tester.tap(find.text('Gửi báo cáo'));
    await tester.pumpAndSettle();
    expect(reports, 1);
    expect(find.text('Bài viết 23'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    h.dispose();
  });

  testWidgets('composer hides navigation and Android Back protects the draft', (
    tester,
  ) async {
    final h = Harness(
      (r) async => r.url.path.endsWith('/followed-areas')
          ? jsonReply('[]', 200)
          : page([]),
      signedIn: true,
    );
    await tester.pumpWidget(FloodAiApp(dependencies: h.dependencies));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tab-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đăng bài'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('post-title')),
      'Bản nháp',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(find.byType(AppBottomNavigation), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Rời màn hình đăng bài?'), findsOneWidget);
    await tester.tap(find.text('Ở lại'));
    await tester.pumpAndSettle();
    expect(find.text('Bản nháp'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rời màn hình'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<AppBottomNavigation>(find.byType(AppBottomNavigation))
          .selectedIndex,
      2,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    h.dispose();
  });

  testWidgets(
    'composer validates and sends pending post without inserting it into public feed',
    (tester) async {
      var creates = 0;
      Map<String, dynamic>? body;
      final h = Harness((r) async {
        if (r.url.path.endsWith('/followed-areas')) return jsonReply('[]', 200);
        if (r.url.path.endsWith('/areas')) {
          return jsonReply(jsonEncode([areaJson(1)]), 200);
        }
        if (r.method == 'POST' && r.url.path.endsWith('/posts')) {
          creates++;
          body = jsonDecode(r.body);
          return jsonReply(jsonEncode(postJson), 201);
        }
        if (r.url.path.endsWith('/me/posts')) return page([postJson]);
        return page([]);
      }, signedIn: true);
      await tester.pumpWidget(FloodAiApp(dependencies: h.dependencies));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tab-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('community-area')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('area-result-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đăng bài'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('post-title')),
        'Tiêu đề',
      );
      await tester.enterText(
        find.byKey(const ValueKey('post-content')),
        'Nội dung',
      );
      await tester.ensureVisible(find.text('Ghi nhận ngập'));
      await tester.tap(find.text('Ghi nhận ngập'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('post-time')));
      await tester.tap(find.byKey(const ValueKey('post-time')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('post-submit')).hitTestable(),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('post-submit')));
      await tester.pumpAndSettle();
      expect(creates, 1);
      expect(body!['postType'], 'FLOOD_REPORT');
      expect(body!['observedAt'], endsWith('Z'));
      expect(find.text('Đã gửi bài viết để duyệt'), findsOneWidget);
      await tester.tap(find.text('Đóng'));
      await tester.pumpAndSettle();
      expect(find.text('Bài của tôi'), findsOneWidget);
      expect(find.text('Chờ duyệt'), findsOneWidget);
      expect(find.byType(AppBottomNavigation), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AppBottomNavigation), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      h.dispose();
    },
  );

  test('known upload rejection can finish without remaining images', () async {
    final h = Harness(
      (r) async => r.url.path.endsWith('/posts')
          ? jsonReply(jsonEncode(postJson), 201)
          : jsonReply('{}', 400),
      signedIn: true,
    );
    final vm = PostComposerViewModel(h.dependencies.community);
    await vm.submit(input, [UploadImage('bad.png', Uint8List(4))]);
    expect(vm.createdPost, isNotNull);
    expect(vm.uncertain, false);
    expect(vm.complete, false);
    vm.finishWithoutRemainingImages();
    expect(vm.complete, true);
    expect(vm.pendingImages, isEmpty);
    vm.dispose();
    h.dispose();
  });

  testWidgets(
    'composer stays reachable with keyboard and large text; photos can be removed',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final h = Harness(
        (r) async => r.url.path.endsWith('/followed-areas')
            ? jsonReply('[]', 200)
            : page([]),
        signedIn: true,
      );
      await tester.pumpWidget(FloodAiApp(dependencies: h.dependencies));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tab-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đăng bài'));
      await tester.pumpAndSettle();
      final scroll = find
          .descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Thêm ảnh'),
        250,
        scrollable: scroll,
      );
      await tester.pumpAndSettle();
      await Scrollable.ensureVisible(
        tester.element(find.text('Thêm ảnh')),
        alignment: .5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Thêm ảnh'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Bỏ ảnh 1'), findsOneWidget);
      await Scrollable.ensureVisible(
        tester.element(find.byTooltip('Bỏ ảnh 1')),
        alignment: .5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Bỏ ảnh 1'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Bỏ ảnh 1'), findsNothing);
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('post-submit')).hitTestable(),
        findsOneWidget,
      );
      expect(
        tester.getRect(find.byKey(const ValueKey('post-submit'))).bottom,
        lessThanOrEqualTo(844 - 280),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      h.dispose();
    },
  );

  for (final size in [
    const Size(390, 844),
    const Size(320, 640),
    const Size(768, 1024),
  ]) {
    testWidgets('feed wraps large text and remains above bottom bar at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final h = Harness((r) async => page([post(23), post(24)]));
      await h.model.select(1, name: 'Khu vực có tên rất dài');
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
              selectedIndex: 2,
              onSelected: (_) {},
            ),
            body: CommunityView(
              model: h.model,
              areas: h.dependencies.areas,
              repository: h.dependencies.community,
              session: h.dependencies.session,
              onSignIn: () {},
              onCompose: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('post-preview-24')),
        300,
        maxScrolls: 35,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      h.dispose();
    });
  }
}
