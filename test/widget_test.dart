import 'package:flood_ai/features/weather/repositories/weather_selection_store.dart';
import 'package:flood_ai/shared/widgets/app_bottom_navigation.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:flood_ai/app/app.dart';
import 'package:flood_ai/app/app_dependencies.dart';
import 'package:flood_ai/core/config/app_config.dart';
import 'package:flood_ai/core/network/api_client.dart';
import 'support/fixtures.dart';

void main() {
  testWidgets(
    'one bottom bar survives area picker, detail and authentication',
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
      expect(find.byType(AppBottomNavigation), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tab-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Khám phá khu vực'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Khu vực 1').first);
      await tester.pumpAndSettle();
      expect(find.text('Cộng đồng tại khu vực'), findsOneWidget);
      expect(find.byType(AppBottomNavigation), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('tab-4')));
      await tester.pumpAndSettle();
      expect(find.text('Đăng nhập FloodAI'), findsOneWidget);
      expect(find.byType(AppBottomNavigation), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('tab-1')));
      await tester.pumpAndSettle();
      expect(find.text('Cộng đồng tại khu vực'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      dependencies.dispose();
    },
  );
}
