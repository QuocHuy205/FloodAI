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

  testWidgets('guest live browsing and controlled authenticated UI scenarios', (
    tester,
  ) async {
    // Real public backend, no private account or persistent database writes.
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
    await tester.tap(find.byKey(const ValueKey('tab-1')));
    await tester.pumpAndSettle();
    expect(find.text('Đăng nhập để lưu khu vực'), findsOneWidget);
    await capture(tester, 'followed-guest-live');
    await tester.tap(find.text('Khám phá khu vực'));
    final deadline = DateTime.now().add(const Duration(seconds: 45));
    final result = find.byWidgetPredicate(
      (w) =>
          w is InkWell &&
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('area-result-'),
    );
    while (result.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
      await tester.pump(const Duration(milliseconds: 100));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    expect(result, findsWidgets);
    expect(find.byType(AppBottomNavigation), findsOneWidget);
    await capture(tester, 'followed-catalog-live');
    await tester.pumpWidget(const SizedBox());
    live.dispose();

    // Fixture-only authenticated writes for deterministic error/undo checks.
    // This transport exists only in integration_test, never in lib/main.dart.
    final saved = <int>{1, 2};
    var secondWeatherFails = true;
    final fixture = AppDependencies(
      ApiClient(
        AppConfig('http://localhost:5289'),
        transport: MockClient((r) async {
          if (r.method != 'GET') {
            final id = int.parse(r.url.pathSegments.last);
            if (r.method == 'PUT') {
              saved.add(id);
            } else {
              saved.remove(id);
            }
            return jsonReply('', 204);
          }
          if (r.url.path.endsWith('/followed-areas')) {
            return jsonReply(
              jsonEncode([
                for (final id in saved)
                  {...areaJson(id), 'followedAt': '2026-11-27T10:00:00Z'},
              ]),
              200,
            );
          }
          if (r.url.path.endsWith('/areas')) {
            return jsonReply(jsonEncode([areaJson(1), areaJson(2)]), 200);
          }
          final id = int.parse(r.url.queryParameters['areaId']!);
          if (id == 2 && secondWeatherFails) {
            secondWeatherFails = false;
            return jsonReply('{}', 503);
          }
          if (r.url.path.endsWith('/forecast')) {
            return jsonReply(jsonEncode(forecastJson(id)), 200);
          }
          return jsonReply(
            jsonEncode({
              ...weatherJson(id),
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
    fixture.api.token = 'test-session';
    fixture.session.user = Account.fromJson(accountJson);
    fixture.session.restoring = false;
    await tester.pumpWidget(FloodAiApp(dependencies: fixture));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tab-1')));
    await tester.pumpAndSettle();
    expect(find.text('Thử lại thời tiết'), findsOneWidget);
    await capture(tester, 'followed-error-fixture');
    await tester.tap(find.text('Thử lại thời tiết'));
    await tester.pumpAndSettle();
    await capture(tester, 'followed-list-fixture');
    await tester.tap(find.byTooltip('Tùy chọn cho Khu vực 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bỏ theo dõi'));
    await tester.pumpAndSettle();
    expect(saved, {2});
    await capture(tester, 'followed-undo-fixture');
    await tester.tap(find.text('Hoàn tác'));
    await tester.pumpAndSettle();
    expect(saved, {1, 2});
    expect(find.byType(AppBottomNavigation), findsOneWidget);
    await tester.tap(find.text('Thêm khu vực'));
    await tester.pumpAndSettle();
    expect(find.text('Đang theo dõi'), findsNWidgets(2));
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('followed-area-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem dự báo thời tiết'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('current-temperature')), findsOneWidget);
    expect(find.byType(AppBottomNavigation), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    fixture.dispose();
  });
}
