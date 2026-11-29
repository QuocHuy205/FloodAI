import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flood_ai/main.dart' as app;
import 'package:flood_ai/shared/widgets/app_bottom_navigation.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  WidgetTester? testerForCapture;
  Future<void> waitFor(Finder finder) async {
    final deadline = DateTime.now().add(const Duration(seconds: 30));
    while (finder.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
      await testerForCapture!.pump(const Duration(milliseconds: 100));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    expect(finder, findsWidgets);
  }

  Future<void> capture(String name) async {
    await testerForCapture!.pumpAndSettle();
    await Future<void>.delayed(const Duration(milliseconds: 350));
    await testerForCapture!.pump();
    final bytes = await binding.takeScreenshot(name);
    final folder = Directory('${Directory.systemTemp.path}/floodai-ui');
    await folder.create(recursive: true);
    await File('${folder.path}/$name.png').writeAsBytes(bytes);
    binding.reportData?.remove('screenshots');
    binding.reportData?['screenshotDirectory'] = folder.path;
  }

  testWidgets('Main, picker and scrolling use real local backend', (
    tester,
  ) async {
    testerForCapture = tester;
    app.main();
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 45),
    );
    await binding.convertFlutterSurfaceToImage();
    await tester.pumpAndSettle();
    expect(find.byType(AppBottomNavigation), findsOneWidget);
    await tester.tap(find.text('Chọn khu vực xem thời tiết'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 45),
    );
    final result = find.byWidgetPredicate(
      (widget) =>
          widget is InkWell &&
          widget.key is ValueKey<String> &&
          (widget.key! as ValueKey<String>).value.startsWith('area-result-'),
    );
    await waitFor(result);
    await capture('weather-picker');
    await tester.tap(result.first);
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 60),
    );
    await waitFor(find.byKey(const ValueKey('current-temperature')));
    expect(find.byType(AppBottomNavigation), findsOneWidget);
    await capture('weather-main');
    final scroll = find
        .descendant(
          of: find.byKey(const PageStorageKey('weather-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Dự báo 7 ngày'),
      240,
      scrollable: scroll,
      maxScrolls: 30,
    );
    await tester.pumpAndSettle();
    await capture('weather-daily');
    await tester.scrollUntilVisible(
      find.text('Nguồn dữ liệu thời tiết'),
      240,
      scrollable: scroll,
      maxScrolls: 30,
    );
    await tester.pumpAndSettle();
    await capture('weather-source');
    expect(tester.takeException(), isNull);
  });
}
