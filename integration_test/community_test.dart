import 'package:flood_ai/features/weather/repositories/weather_selection_store.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flood_ai/app/app.dart';
import 'package:flood_ai/app/app_dependencies.dart';
import 'package:flood_ai/core/config/app_config.dart';
import 'package:flood_ai/core/network/api_client.dart';
import 'package:flood_ai/features/auth/models/account.dart';
import 'package:flood_ai/features/community/models/community.dart';
import 'package:flood_ai/features/community/services/gallery_image_selector.dart';
import 'package:flood_ai/shared/widgets/app_bottom_navigation.dart';
import '../test/support/fixtures.dart';

class TestGallery extends GalleryImageSelector {
  TestGallery(this.image);
  final UploadImage image;
  @override
  Future<List<UploadImage>> pick() async => [image];
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final names = <String>[];
  Future<void> capture(WidgetTester tester, String name) async {
    await tester.pumpAndSettle();
    await Future<void>.delayed(const Duration(milliseconds: 350));
    await tester.pump();
    final bytes = await binding.takeScreenshot(name);
    final folder = Directory('${Directory.systemTemp.path}/floodai-ui');
    await folder.create(recursive: true);
    await File('${folder.path}/$name.png').writeAsBytes(bytes);
    names.add(name);
    binding.reportData?.remove('screenshots');
    binding.reportData?['screenshotDirectory'] = folder.path;
    binding.reportData?['screenshotNames'] = names;
  }

  Future<void> center(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      final scope = find.byType(CustomScrollView).evaluate().isNotEmpty
          ? find.byType(CustomScrollView)
          : find.byType(ListView);
      await tester.scrollUntilVisible(
        finder,
        -300,
        scrollable: find
            .descendant(of: scope, matching: find.byType(Scrollable))
            .first,
        maxScrolls: 40,
      );
      await tester.pumpAndSettle();
    }
    await Scrollable.ensureVisible(tester.element(finder), alignment: .5);
    await tester.pumpAndSettle();
  }

  Finder vertical() => find
      .descendant(
        of: find.byType(CustomScrollView),
        matching: find.byType(Scrollable),
      )
      .first;
  Future<void> selectArea(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('community-area')));
    await tester.pumpAndSettle();
    final result = find.byWidgetPredicate(
      (w) =>
          w is InkWell &&
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('area-result-'),
    );
    final deadline = DateTime.now().add(const Duration(seconds: 40));
    while (result.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
      await tester.pump(const Duration(milliseconds: 100));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    expect(result, findsWidgets);
    await tester.tap(result.first);
    await tester.pumpAndSettle();
  }

  Map<String, Object?> approved(int id, String type) => {
    ...postJson,
    'id': id,
    'title': 'Thông tin cộng đồng $id',
    'content': 'Nội dung kiểm thử giao diện, không phản ánh sự kiện thực tế.',
    'postType': type,
    'moderationStatus': 'APPROVED',
    'publishedAt': '2026-11-27T10:30:00Z',
    'media': id == 23
        ? [
            {'id': 101, 'mediaType': 'image/jpeg', 'sortOrder': 0},
          ]
        : [],
  };
  http.Response feed(List<Object?> items, {int page = 1, bool more = false}) =>
      jsonReply(
        jsonEncode({
          'page': page,
          'pageSize': 20,
          'hasNextPage': more,
          'items': items,
        }),
        200,
      );

  testWidgets(
    'community live browsing; fixture pagination/report/composer/image/moderation',
    (tester) async {
      final live = AppDependencies(
        ApiClient(AppConfig.fromEnvironment()),
        locationStore: MemoryWeatherSelectionStore(),
        store: MemoryTokenStore(),
      );
      await live.session.restore();
      await tester.pumpWidget(FloodAiApp(dependencies: live));
      await tester.pumpAndSettle();
      await binding.convertFlutterSurfaceToImage();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tab-2')));
      await tester.pumpAndSettle();
      await selectArea(tester);
      await capture(tester, 'community-empty-live');
      await tester.tap(find.text('Đăng bài'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('auth-heading')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      live.dispose();

      final photo = await rootBundle.load('assets/weather/cloudy.jpg');
      final gallery = TestGallery(
        UploadImage(
          'test.jpg',
          photo.buffer.asUint8List(photo.offsetInBytes, photo.lengthInBytes),
        ),
      );
      final posts = [
        approved(23, 'FLOOD_REPORT'),
        approved(24, 'WEATHER_UPDATE'),
      ];
      Map<String, Object?>? created;
      var uploads = 0, reports = 0, pageFails = true;
      final fixture = AppDependencies(
        ApiClient(
          AppConfig('http://localhost:5289'),
          transport: MockClient((r) async {
            if (r.url.path.endsWith('/followed-areas')) {
              return jsonReply('[]', 200);
            }
            if (r.url.path.endsWith('/areas')) {
              return jsonReply(jsonEncode([areaJson(1)]), 200);
            }
            if (r.url.path.endsWith('/media/101')) {
              return http.Response.bytes(
                gallery.image.bytes,
                200,
                headers: {'content-type': 'image/jpeg'},
              );
            }
            if (r.url.path.endsWith('/content-reports')) {
              reports++;
              return jsonReply('{"id":1,"status":"PENDING"}', 201);
            }
            if (r.method == 'POST' && r.url.path.endsWith('/posts')) {
              created = {
                ...postJson,
                ...jsonDecode(r.body) as Map<String, dynamic>,
                'id': 88,
              };
              return jsonReply(jsonEncode(created), 201);
            }
            if (r.method == 'POST' && r.url.path.endsWith('/media')) {
              uploads++;
              created!['media'] = [
                {'id': 101, 'mediaType': 'image/jpeg', 'sortOrder': 0},
              ];
              return jsonReply(
                '{"id":101,"mediaType":"image/jpeg","sortOrder":0}',
                201,
              );
            }
            if (r.url.path.endsWith('/me/posts')) {
              return feed(created == null ? [] : [created]);
            }
            if (r.url.path.endsWith('/posts')) {
              final pageNo = int.parse(r.url.queryParameters['page'] ?? '1');
              if (pageNo == 2 && pageFails) {
                pageFails = false;
                return jsonReply('{}', 503);
              }
              final type = r.url.queryParameters['type'];
              if (type != null) {
                return feed(posts.where((p) => p['postType'] == type).toList());
              }
              return pageNo == 1
                  ? feed(posts, more: true)
                  : feed([approved(25, 'DISCUSSION')], page: 2);
            }
            return jsonReply('{}', 404);
          }),
        ),
        locationStore: MemoryWeatherSelectionStore(),
        store: MemoryTokenStore(),
        gallery: gallery,
      );
      fixture.session.restoring = false;
      fixture.session.user = Account.fromJson(accountJson);
      fixture.api.token = 'fixture';
      await tester.pumpWidget(FloodAiApp(dependencies: fixture));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tab-2')));
      await tester.pumpAndSettle();
      await selectArea(tester);
      await capture(tester, 'community-feed-fixture');
      await tester.scrollUntilVisible(
        find.text('Tải thêm'),
        260,
        scrollable: vertical(),
      );
      await tester.pumpAndSettle();
      await center(tester, find.text('Tải thêm'));
      await tester.tap(find.text('Tải thêm'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Chưa tải được trang tiếp theo.'),
        findsOneWidget,
      );
      await capture(tester, 'community-page-error-fixture');
      await tester.tap(find.text('Thử lại'));
      await tester.pumpAndSettle();
      expect(find.text('Thông tin cộng đồng 25'), findsOneWidget);
      await center(
        tester,
        find.byKey(const ValueKey('community-type-WEATHER_UPDATE')),
      );
      await tester.tap(
        find.byKey(const ValueKey('community-type-WEATHER_UPDATE')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Thông tin cộng đồng 23'), findsNothing);
      expect(find.text('Thông tin cộng đồng 24'), findsOneWidget);
      await capture(tester, 'community-filter-fixture');
      await tester.tap(find.byTooltip('Tùy chọn bài viết 24'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Báo cáo bài viết'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('report-reason')),
        'Lý do kiểm thử',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await capture(tester, 'community-report-fixture');
      await tester.tap(find.text('Gửi báo cáo'));
      await tester.pumpAndSettle();
      expect(reports, 1);
      expect(find.text('Thông tin cộng đồng 24'), findsOneWidget);
      await center(tester, find.text('Đăng bài'));
      await tester.tap(find.text('Đăng bài'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('post-title')),
        'Bài gửi duyệt kiểm thử',
      );
      await tester.enterText(
        find.byKey(const ValueKey('post-content')),
        'Nội dung kiểm thử, không phải sự kiện thực tế.',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await center(tester, find.text('Ghi nhận ngập'));
      await tester.tap(find.text('Ghi nhận ngập'));
      await tester.pumpAndSettle();
      await capture(tester, 'community-composer-fixture');
      await tester.tap(find.byKey(const ValueKey('tab-0')));
      await tester.pumpAndSettle();
      expect(find.text('Rời màn hình đăng bài?'), findsOneWidget);
      await tester.tap(find.text('Ở lại'));
      await tester.pumpAndSettle();
      final formScroll = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('post-time')),
        220,
        scrollable: formScroll,
      );
      await tester.pumpAndSettle();
      await center(tester, find.byKey(const ValueKey('post-time')));
      await tester.tap(find.byKey(const ValueKey('post-time')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Thêm ảnh'),
        220,
        scrollable: formScroll,
      );
      await tester.pumpAndSettle();
      await center(tester, find.text('Thêm ảnh'));
      await tester.tap(find.text('Thêm ảnh'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Bỏ ảnh 1'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('post-submit')),
        220,
        scrollable: formScroll,
      );
      await tester.pumpAndSettle();
      await capture(tester, 'community-composer-images-fixture');
      await center(tester, find.byKey(const ValueKey('post-submit')));
      await tester.tap(find.byKey(const ValueKey('post-submit')));
      await tester.pumpAndSettle();
      expect(find.text('Đã gửi bài viết để duyệt'), findsOneWidget);
      expect(uploads, 1);
      await tester.tap(find.text('Đóng'));
      await tester.pumpAndSettle();
      expect(find.text('Chờ duyệt'), findsOneWidget);
      await capture(tester, 'community-pending-fixture');
      expect(find.byType(AppBottomNavigation), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      fixture.dispose();
    },
  );
}
