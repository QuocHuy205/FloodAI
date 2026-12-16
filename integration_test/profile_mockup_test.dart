import 'dart:io';

import 'package:flood_ai/app/app.dart';
import 'package:flood_ai/app/app_dependencies.dart';
import 'package:flood_ai/core/config/app_config.dart';
import 'package:flood_ai/core/network/api_client.dart';
import 'package:flood_ai/features/weather/repositories/weather_selection_store.dart';
import 'package:flood_ai/shared/widgets/app_bottom_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';

import '../test/support/fixtures.dart';
import '../test/support/flow_fixtures.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('four mockup surfaces and Profile entry points', (tester) async {
    final store = MemoryTokenStore();
    final fixture = AppDependencies(
      ApiClient(
        AppConfig('https://fixture.invalid'),
        transport: MockClient((request) async {
          final path = request.url.path;
          if (request.method != 'GET') {
            throw StateError('Unexpected write: $path');
          }
          return switch (path) {
            '/api/v1/me' => flowReply({
              ...accountJson,
              'displayName': 'Nguyễn Văn An',
              'email': 'an.nguyen@example.com',
            }),
            '/api/v1/me/followed-areas' => flowReply([
              for (var id = 1; id <= 3; id++)
                {...areaJson(id), 'followedAt': '2026-11-30T05:00:00Z'},
            ]),
            '/api/v1/weather/current' => flowReply(
              weatherJson(int.parse(request.url.queryParameters['areaId']!)),
            ),
            '/api/v1/me/follows' => flowReply({
              'areas': [],
              'forecasts': [
                for (final code in ['nong_son', 'kim_long'])
                  {
                    'targetType': 'FORECAST_LOCATION',
                    'targetCode': code,
                    'available': code == 'nong_son',
                  },
              ],
            }),
            '/api/v1/me/posts' => flowReply({
              'page': 1,
              'pageSize': 20,
              'hasNextPage': false,
              'items': [],
            }),
            _ => flowTransport(request),
          };
        }),
      ),
      store: store,
      locationStore: MemoryWeatherSelectionStore(),
    );
    addTearDown(fixture.dispose);

    final shots = <String>[];
    Future<void> capture(String name) async {
      final images = find.byType(Image).evaluate().toList();
      await tester.runAsync(() async {
        for (final image in images) {
          await precacheImage((image.widget as Image).image, image);
        }
        for (final element in find.byType(CircleAvatar).evaluate()) {
          if ((element.widget as CircleAvatar).backgroundImage
              case final image?) {
            await precacheImage(image, element);
          }
        }
      });
      await tester.pumpAndSettle();
      final bytes = await binding.takeScreenshot(name);
      final folder = Directory('${Directory.systemTemp.path}/floodai-ui');
      await folder.create(recursive: true);
      await File('${folder.path}/$name.png').writeAsBytes(bytes);
      shots.add(name);
      binding.reportData?.remove('screenshots');
      binding.reportData?['screenshotDirectory'] = folder.path;
      binding.reportData?['screenshotNames'] = shots;
    }

    Future<void> press(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    final nav = find.byType(AppBottomNavigation);
    final heading = find.byKey(const ValueKey('auth-heading'));
    final guest = find.byKey(const ValueKey('auth-guest'));
    final register = find.byKey(const ValueKey('profile-register'));
    await fixture.session.restore();
    await tester.pumpWidget(FloodAiApp(dependencies: fixture));
    await tester.pumpAndSettle();
    await binding.convertFlutterSurfaceToImage();
    await tester.pumpAndSettle();

    await press(find.byKey(const ValueKey('tab-4')));
    expect(find.text('Chưa đăng nhập'), findsOneWidget);
    expect(tester.widget<AppBottomNavigation>(nav).selectedIndex, 4);
    await capture('mockup-profile-guest');

    await press(find.byKey(const ValueKey('profile-login')));
    final loginRoute = ModalRoute.of(tester.element(heading))!;
    expect(loginRoute.settings.name, '/auth/login');
    expect(nav, findsNothing);
    await capture('mockup-login');

    await press(find.byKey(const ValueKey('auth-switch')));
    final registerRoute = ModalRoute.of(tester.element(heading))!;
    expect(registerRoute.settings.name, '/auth/register');
    expect(registerRoute, isNot(same(loginRoute)));
    await capture('mockup-register');
    await press(guest);
    expect(find.text('Chưa đăng nhập'), findsOneWidget);
    await press(register);
    expect(
      ModalRoute.of(tester.element(heading))!.settings.name,
      '/auth/register',
    );
    await press(guest);

    store.value = 'visual-test-session';
    await fixture.session.restore();
    await tester.pumpAndSettle();
    expect(find.text('Nguyễn Văn An'), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-shortcut-0')), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(tester.widget<AppBottomNavigation>(nav).selectedIndex, 4);
    await capture('mockup-profile-member');

    await press(find.text('Đổi mật khẩu'));
    expect(find.text('Mật khẩu hiện tại'), findsOneWidget);
    await press(find.text('Hủy'));
    expect(find.text('Mật khẩu hiện tại'), findsNothing);
    final postsShortcut = find.byKey(const ValueKey('profile-shortcut-2'));
    await tester.scrollUntilVisible(
      postsShortcut,
      -150,
      scrollable: find.descendant(
        of: find.byKey(const PageStorageKey('mobile-profile-scroll')),
        matching: find.byType(Scrollable),
      ),
    );
    await press(postsShortcut);
    expect(find.text('Bài của tôi'), findsOneWidget);
    await press(find.byType(BackButton));
    await press(find.byKey(const ValueKey('profile-shortcut-1')));
    expect(nav, findsNothing);
    expect(find.text('Điểm dự báo đã lưu'), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'Đang theo dõi'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
