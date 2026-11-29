import 'package:flood_ai/features/weather/repositories/weather_selection_store.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flood_ai/app/app.dart';
import 'package:flood_ai/app/app_dependencies.dart';
import 'package:flood_ai/core/config/app_config.dart';
import 'package:flood_ai/core/network/api_client.dart';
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

  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    final deadline = DateTime.now().add(const Duration(seconds: 45));
    while (finder.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
      await tester.pump(const Duration(milliseconds: 100));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    expect(finder, findsWidgets);
  }

  Future<void> openPublicArea(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('tab-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Khám phá khu vực'));
    await tester.pumpAndSettle();
    final result = find.byWidgetPredicate(
      (w) =>
          w is InkWell &&
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('area-result-'),
    );
    await waitFor(tester, result);
    await tester.tap(result.first);
    await tester.pumpAndSettle();
  }

  testWidgets('overview live public data and fixture reading/navigation states', (
    tester,
  ) async {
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
    await openPublicArea(tester);
    await waitFor(tester, find.byKey(const ValueKey('overview-temperature')));
    expect(find.text('Cộng đồng tại khu vực'), findsOneWidget);
    expect(find.byType(AppBottomNavigation), findsOneWidget);
    await capture(tester, 'overview-live');
    await tester.ensureVisible(find.text('Xem tất cả bài viết'));
    await tester.tap(find.text('Xem tất cả bài viết'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Khu vực: '), findsOneWidget);
    await capture(tester, 'overview-community-live');
    await tester.pumpWidget(const SizedBox());
    live.dispose();

    var weatherFails = true;
    final posts = [
      for (final id in [23, 24])
        {
          ...postJson,
          'id': id,
          'title': 'Ghi nhận tại khu vực $id',
          'content':
              'Nội dung do cộng đồng chia sẻ để kiểm tra bố cục và điều hướng.',
          'moderationStatus': 'APPROVED',
          'publishedAt': '2026-11-27T10:30:00Z',
        },
    ];
    final fixture = AppDependencies(
      ApiClient(
        AppConfig('http://localhost:5289'),
        transport: MockClient((r) async {
          if (r.url.path.endsWith('/areas')) {
            return jsonReply(jsonEncode([areaJson(1)]), 200);
          }
          if (r.url.path.endsWith('/posts')) {
            return jsonReply(
              jsonEncode({
                'page': 1,
                'pageSize': 2,
                'hasNextPage': false,
                'items': posts,
              }),
              200,
            );
          }
          if (r.url.path.endsWith('/posts/23')) {
            return jsonReply(jsonEncode(posts.first), 200);
          }
          if (r.url.path.endsWith('/current') && weatherFails) {
            weatherFails = false;
            return jsonReply('{}', 503);
          }
          if (r.url.path.endsWith('/forecast')) {
            return jsonReply(jsonEncode(forecastJson(1)), 200);
          }
          return jsonReply(
            jsonEncode({
              ...weatherJson(1),
              'temperatureC': 24,
              'weatherCode': 3,
              'isDay': true,
            }),
            200,
          );
        }),
      ),
      locationStore: MemoryWeatherSelectionStore(),
      store: MemoryTokenStore(),
    );
    await fixture.session.restore();
    await tester.pumpWidget(FloodAiApp(dependencies: fixture));
    await tester.pumpAndSettle();
    await openPublicArea(tester);
    await capture(tester, 'overview-error-fixture');
    expect(find.text('Ghi nhận tại khu vực 23'), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    await capture(tester, 'overview-fixture');
    await tester.ensureVisible(find.byKey(const ValueKey('post-preview-23')));
    await tester.tap(find.byKey(const ValueKey('post-preview-23')));
    await tester.pumpAndSettle();
    expect(find.text('Bài viết'), findsOneWidget);
    await capture(tester, 'overview-post-fixture');
    expect(find.byType(AppBottomNavigation), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(
      tester.element(find.text('Xem dự báo thời tiết')),
      alignment: .5,
    );
    await tester.pumpAndSettle();
    expect(find.text('Xem dự báo thời tiết').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Xem dự báo thời tiết'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('current-temperature')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    fixture.dispose();
  });
}
