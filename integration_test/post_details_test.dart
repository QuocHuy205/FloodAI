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
import 'package:flood_ai/core/network/api_exception.dart';
import 'package:flood_ai/features/auth/models/account.dart';
import 'package:flood_ai/shared/widgets/app_bottom_navigation.dart';
import '../test/support/fixtures.dart';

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

  Future<void> show(
    WidgetTester tester,
    Finder target, {
    double delta = 260,
  }) async {
    if (target.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        target,
        delta,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
        maxScrolls: 40,
      );
      await tester.pumpAndSettle();
    }
    await Scrollable.ensureVisible(tester.element(target), alignment: .5);
    await tester.pumpAndSettle();
  }

  Map<String, Object?> comment(int id, {String status = 'APPROVED'}) => {
    'id': id,
    'postId': 23,
    'author': {
      'id': id == 42 ? 7 : 8,
      'displayName': id == 42 ? 'Tôi' : 'Người đọc',
    },
    'content': id == 42
        ? 'Bình luận thử giao diện'
        : 'Thông tin kiểm thử, không phản ánh sự kiện thực tế.',
    'moderationStatus': status,
    'createdAt': '2026-11-27T11:00:00Z',
    'publishedAt': status == 'APPROVED' ? '2026-11-27T11:00:00Z' : null,
    'moderationReason': null,
  };
  http.Response page(
    List<Object?> items, {
    int number = 1,
    bool more = false,
  }) => jsonReply(
    jsonEncode({
      'page': number,
      'pageSize': 20,
      'hasNextPage': more,
      'items': items,
    }),
    200,
  );

  testWidgets('detail comments, media, report, retry, ownership and navigation', (
    tester,
  ) async {
    final live = ApiClient(AppConfig.fromEnvironment());
    expect(await live.health(), true);
    await expectLater(
      live.request('GET', 'posts/9223372036854775807/comments'),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 404)),
    );
    live.close();
    // Use Flutter's input adapter so delayed native IME state cannot overwrite test text.
    tester.testTextInput.register();
    addTearDown(tester.testTextInput.unregister);
    final photo = await rootBundle.load('assets/weather/cloudy.jpg');
    final post = {
      ...postJson,
      'title': 'Tình hình tại khu vực — kiểm thử giao diện',
      'content':
          'Nội dung minh họa để kiểm tra bố cục bài viết và bình luận. Không phản ánh sự kiện thực tế.',
      'moderationStatus': 'APPROVED',
      'publishedAt': '2026-11-27T10:30:00Z',
      'media': [
        {'id': 101, 'mediaType': 'image/jpeg', 'sortOrder': 0},
      ],
    };
    var failPage = true, unavailable = false, sends = 0, reports = 0;
    final created = <Map<String, Object?>>[];
    final deps = AppDependencies(
      ApiClient(
        AppConfig('http://localhost:5289'),
        transport: MockClient((r) async {
          final path = r.url.path;
          if (path.endsWith('/areas')) {
            return jsonReply(jsonEncode([areaJson(1)]), 200);
          }
          if (path.endsWith('/followed-areas')) return jsonReply('[]', 200);
          if (path.endsWith('/media/101')) {
            return http.Response.bytes(
              photo.buffer.asUint8List(
                photo.offsetInBytes,
                photo.lengthInBytes,
              ),
              200,
              headers: {'content-type': 'image/jpeg'},
            );
          }
          if (path.endsWith('/content-reports')) {
            final body = jsonDecode(r.body) as Map;
            expect(body['commentId'], 1);
            expect(body['postId'], isNull);
            reports++;
            return jsonReply('{}', 201);
          }
          if (path.endsWith('/me/comments')) {
            return page(created.reversed.toList());
          }
          if (path.contains('/me/comments/')) {
            return jsonReply(jsonEncode(created.last), 200);
          }
          if (path.endsWith('/posts/23/comments')) {
            if (unavailable) return jsonReply('{}', 404);
            if (r.method == 'POST') {
              sends++;
              final value = comment(
                42,
                status: sends == 1 ? 'APPROVED' : 'PENDING',
              );
              created.add(value);
              return jsonReply(jsonEncode(value), 201);
            }
            final number = int.parse(r.url.queryParameters['page'] ?? '1');
            if (number == 2 && failPage) return jsonReply('{}', 503);
            return page(
              number == 1 ? [comment(1)] : [comment(2)],
              number: number,
              more: number == 1,
            );
          }
          if (path.endsWith('/posts/23')) {
            return unavailable
                ? jsonReply('{}', 404)
                : jsonReply(jsonEncode(post), 200);
          }
          if (path.endsWith('/posts')) return page([post]);
          return jsonReply('{}', 404);
        }),
      ),
      locationStore: MemoryWeatherSelectionStore(),
      store: MemoryTokenStore(),
    );
    deps.session.restoring = false;
    deps.session.user = Account.fromJson(accountJson);
    deps.api.token = 'fixture';
    await tester.pumpWidget(FloodAiApp(dependencies: deps));
    await tester.pumpAndSettle();
    await binding.convertFlutterSurfaceToImage();
    await tester.tap(find.byKey(const ValueKey('tab-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('community-area')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('area-result-1')));
    await tester.pumpAndSettle();
    final preview = find.byKey(const ValueKey('post-preview-23'));
    await show(tester, preview);
    await tester.tap(preview);
    await tester.pumpAndSettle();
    expect(find.text('Bài viết'), findsOneWidget);
    expect(find.byType(AppBottomNavigation), findsNothing);
    await capture(tester, 'detail-header-fixture');
    final semantics = tester.ensureSemantics();
    await tester.pump();
    final photoControl = find.bySemanticsLabel(
      'Xem ảnh đính kèm toàn màn hình',
    );
    await show(tester, photoControl);
    await tester.tap(photoControl);
    semantics.dispose();
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await capture(tester, 'detail-photo-fixture');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await show(tester, find.text('Tải thêm bình luận'));
    await tester.tap(find.text('Tải thêm bình luận'));
    await tester.pumpAndSettle();
    await capture(tester, 'detail-page-error-fixture');
    failPage = false;
    await show(tester, find.text('Thử lại'));
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    await show(tester, find.byTooltip('Tùy chọn bình luận 1'), delta: -260);
    await tester.tap(find.byTooltip('Tùy chọn bình luận 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Báo cáo bình luận'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).last,
      'Kiểm thử báo cáo bình luận',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await capture(tester, 'detail-report-fixture');
    await tester.tap(find.text('Gửi báo cáo'));
    await tester.pumpAndSettle();
    expect(reports, 1);
    ScaffoldMessenger.of(
      tester.element(find.text('Bài viết')),
    ).hideCurrentSnackBar();
    await tester.pumpAndSettle();
    final input = find.byKey(const ValueKey('comment-input'));
    final submit = find.byKey(const ValueKey('comment-submit'));
    await show(tester, input);
    await tester.enterText(input, 'Bình luận thử giao diện');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await show(tester, submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(sends, 1);
    expect(
      find.text('Đã gửi bình luận. Bình luận đã được công khai.'),
      findsOneWidget,
    );
    await show(
      tester,
      find.byKey(const ValueKey('own-comment-42')),
      delta: -260,
    );
    await capture(tester, 'detail-approved-fixture');
    await show(tester, submit);
    expect(
      tester.getBottomRight(submit).dy,
      lessThan(tester.view.physicalSize.height / tester.view.devicePixelRatio),
    );
    await capture(tester, 'detail-form-fixture');
    await show(tester, input);
    await tester.enterText(input, 'Bình luận thử giao diện');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await show(tester, submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    final deadline = DateTime.now().add(const Duration(seconds: 5));
    while (sends < 2 && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(sends, 2);
    await show(
      tester,
      find.byKey(const ValueKey('own-comment-42')),
      delta: -260,
    );
    await capture(tester, 'detail-pending-fixture');
    await show(tester, input);
    await tester.enterText(input, 'Bản nháp chưa gửi');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tab-1')));
    await tester.pumpAndSettle();
    expect(find.text('Bỏ nội dung bình luận?'), findsOneWidget);
    await tester.tap(find.text('Ở lại'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(input).controller!.text,
      'Bản nháp chưa gửi',
    );
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bỏ nội dung'));
    await tester.pumpAndSettle();
    expect(preview, findsOneWidget);
    unavailable = true;
    await tester.tap(preview);
    await tester.pumpAndSettle();
    expect(find.text('Bài viết không còn khả dụng'), findsOneWidget);
    await capture(tester, 'detail-unavailable-fixture');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    deps.dispose();
  });
}
