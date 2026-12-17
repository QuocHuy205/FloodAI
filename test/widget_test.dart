import 'dart:async';
import 'dart:convert';

import 'package:flood_ai/app/app.dart';
import 'package:flood_ai/app/app_dependencies.dart';
import 'package:flood_ai/core/config/app_config.dart';
import 'package:flood_ai/core/network/api_client.dart';
import 'package:flood_ai/features/community/views/community_view.dart';
import 'package:flood_ai/features/weather/repositories/weather_selection_store.dart';
import 'package:flood_ai/shared/widgets/app_bottom_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fixtures.dart';
import 'support/flow_fixtures.dart';

void main() {
  testWidgets(
    'Android hides navigation on subroutes and restores weather after Back',
    (tester) async {
      final dependencies = AppDependencies(
        ApiClient(
          AppConfig('http://localhost:5289'),
          transport: MockClient(
            (r) async => jsonReply(jsonEncode([areaJson(1)]), 200),
          ),
        ),
        locationStore: MemoryWeatherSelectionStore(),
        store: MemoryTokenStore(),
      );
      await dependencies.session.restore();
      await tester.pumpWidget(FloodAiApp(dependencies: dependencies));
      await tester.pumpAndSettle();
      expect(find.byType(AppBottomNavigation), findsOneWidget);
      await tester.tap(find.text('Chọn khu vực xem thời tiết'));
      await tester.pumpAndSettle();
      expect(find.text('Chọn khu vực'), findsOneWidget);
      expect(find.byType(AppBottomNavigation), findsNothing);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tab-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Khám phá khu vực'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Khu vực 1').first);
      await tester.pumpAndSettle();
      expect(find.text('Cộng đồng tại khu vực'), findsOneWidget);
      expect(find.byType(AppBottomNavigation), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AppBottomNavigation), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('tab-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('community-area')));
      await tester.pumpAndSettle();
      expect(find.byType(BackButton), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(CommunityView), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('tab-0')));
      await tester.pumpAndSettle();
      expect(find.text('Chọn khu vực xem thời tiết'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('tab-4')));
      await tester.pumpAndSettle();
      expect(find.text('Chưa đăng nhập'), findsOneWidget);
      expect(find.byType(AppBottomNavigation), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('tab-1')));
      await tester.pumpAndSettle();
      expect(find.text('Khám phá khu vực'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      dependencies.dispose();
    },
  );

  testWidgets('all five tabs keep their routes, scroll and loaded data', (
    tester,
  ) async {
    final calls = <String, int>{};
    final locations = Completer<http.Response>();
    final dependencies = AppDependencies(
      ApiClient(
        AppConfig('http://localhost:5289'),
        transport: MockClient((request) async {
          final path = request.url.path;
          calls.update(path, (count) => count + 1, ifAbsent: () => 1);
          if (path == '/api/v1/areas') {
            return jsonReply(
              jsonEncode([for (var id = 1; id <= 30; id++) areaJson(id)]),
              200,
            );
          }
          if (path == '/api/v1/forecast-locations') return locations.future;
          return flowTransport(request);
        }),
      ),
      locationStore: MemoryWeatherSelectionStore(),
      store: MemoryTokenStore(),
    );
    addTearDown(dependencies.dispose);
    await dependencies.session.restore();
    await tester.pumpWidget(FloodAiApp(dependencies: dependencies));
    await tester.pumpAndSettle();

    Finder tab(int index) => find.byKey(ValueKey('tab-$index'));
    int selected() => tester
        .widget<AppBottomNavigation>(find.byType(AppBottomNavigation))
        .selectedIndex;
    Future<void> select(int index) async {
      await tester.tap(tab(index));
      await tester.pumpAndSettle();
      expect(selected(), index);
    }

    expect(selected(), 0);
    await tester.tap(find.text('Chọn khu vực xem thời tiết'));
    await tester.pumpAndSettle();
    final areaList = find.byType(Scrollable).first;
    expect(find.byType(AppBottomNavigation), findsNothing);
    final viewport = tester.getRect(areaList);

    await tester.drag(areaList, const Offset(0, -650));
    await tester.pumpAndSettle();
    final position = tester.state<ScrollableState>(areaList).position;
    final before = position.pixels;
    expect(before, greaterThan(0));
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('Khu vực 30')).bottom,
      lessThan(viewport.bottom),
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await select(1);
    expect(find.text('Khám phá khu vực'), findsOneWidget);
    await select(2);
    expect(find.byType(CommunityView), findsOneWidget);
    await tester.tap(tab(3));
    await tester.pump();
    expect(selected(), 3);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics && widget.properties.label == 'Đang tải dự báo',
      ),
      findsOneWidget,
    );
    locations.complete(flowReply([flowLocationJson()]));
    await tester.pumpAndSettle();
    expect(find.text('Nông Sơn'), findsOneWidget);
    final firstVisitCalls = Map<String, int>.of(calls);
    expect(firstVisitCalls['/api/v1/forecast-locations'], 1);
    await select(4);
    expect(find.text('Chưa đăng nhập'), findsOneWidget);
    expect(find.text('Giới thiệu FloodAI'), findsOneWidget);
    expect(find.text('Nguồn dữ liệu'), findsNothing);
    expect(find.text('Kiểm tra kết nối'), findsNothing);

    for (final index in [1, 3, 2, 4, 0]) {
      await tester.tap(tab(index));
      await tester.pump(const Duration(milliseconds: 30));
      expect(selected(), index);
      expect(
        tester.widget<IndexedStack>(find.byType(IndexedStack)).index,
        index,
      );
    }
    await tester.pumpAndSettle();
    expect(find.text('Chọn khu vực xem thời tiết'), findsOneWidget);
    expect(calls, firstVisitCalls);

    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pump();
    await tester.tap(tab(4));
    await tester.pump();
    expect(
      tester.getCenter(find.byKey(const ValueKey('bottom-navigation-pill'))).dx,
      closeTo(tester.getCenter(tab(4)).dx, .01),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
