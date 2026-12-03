import 'package:flood_ai/core/theme/app_theme.dart';
import 'package:flood_ai/shared/widgets/app_bottom_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const pill = ValueKey('bottom-navigation-pill');
  const surface = ValueKey('bottom-navigation-surface');
  Finder tab(int index) => find.byKey(ValueKey('tab-$index'));

  setUpAll(() async {
    final loader = FontLoader('BeVietnamPro');
    for (final weight in ['Medium', 'SemiBold']) {
      loader.addFont(rootBundle.load('assets/fonts/BeVietnamPro-$weight.ttf'));
    }
    await loader.load();
  });

  testWidgets('pill slides, retargets in flight and honors reduced motion', (
    tester,
  ) async {
    final selections = <int>[];
    var selected = 0;
    var reduceMotion = false;
    late StateSetter rebuild;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(disableAnimations: reduceMotion),
              child: Scaffold(
                bottomNavigationBar: AppBottomNavigation(
                  selectedIndex: selected,
                  onSelected: (index) => setState(() {
                    selections.add(index);
                    selected = index;
                  }),
                ),
              ),
            );
          },
        ),
      ),
    );
    double pillX() => tester.getCenter(find.byKey(pill)).dx;
    double tabX(int index) => tester.getCenter(tab(index)).dx;

    expect(pillX(), closeTo(tabX(0), .01));
    await tester.tap(tab(4));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(pillX(), inExclusiveRange(tabX(0), tabX(4)));

    final interruptedX = pillX();
    await tester.tap(tab(1));
    await tester.pump();
    expect(pillX(), closeTo(interruptedX, .01));
    await tester.pump(const Duration(milliseconds: 280));
    expect(pillX(), closeTo(tabX(1), .01));
    await tester.tap(tab(1));
    expect(selections, [4, 1]);

    await tester.tap(tab(3));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    rebuild(() => reduceMotion = true);
    await tester.pump();
    expect(pillX(), closeTo(tabX(3), .01));
    await tester.tap(tab(2));
    await tester.pump();
    expect(pillX(), closeTo(tabX(2), .01));
  });

  testWidgets('narrow bar supports large labels, semantics and safe insets', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();

    Future<void> pumpWithInsets({required bool keyboard}) => tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(2),
              padding: EdgeInsets.only(bottom: keyboard ? 0 : 24),
              viewPadding: const EdgeInsets.only(bottom: 24),
              viewInsets: EdgeInsets.only(bottom: keyboard ? 250 : 0),
            ),
            child: Scaffold(
              extendBody: true,
              body: const SizedBox.expand(key: ValueKey('content')),
              bottomNavigationBar: AppBottomNavigation(
                selectedIndex: 2,
                onSelected: (_) {},
              ),
            ),
          ),
        ),
      ),
    );

    await pumpWithInsets(keyboard: false);
    final bar = tester.getRect(find.byKey(surface));
    expect(bar.left, 12);
    expect(bar.right, 308);
    expect(bar.height, 72);
    expect(bar.bottom, 640 - 24 - 8);
    expect(tester.getBottomLeft(find.byKey(const ValueKey('content'))).dy, 640);
    for (final (index, (_, label))
        in AppBottomNavigation.destinations.indexed) {
      final bounds = tester.getRect(tab(index));
      expect(bounds.width, greaterThanOrEqualTo(48));
      expect(bounds.height, greaterThanOrEqualTo(48));
      final labelBounds = tester.getRect(find.text(label));
      expect(bounds.contains(labelBounds.center), isTrue);
      expect(labelBounds.width, lessThan(bounds.width));
      expect(tester.widget<Text>(find.text(label)).maxLines, 1);
      final node = tester.getSemantics(find.bySemanticsLabel(label));
      expect(node.getSemanticsData().role, SemanticsRole.tab);
      expect(
        node,
        containsSemantics(isSelected: index == 2, hasTapAction: true),
      );
    }
    semantics.dispose();

    await pumpWithInsets(keyboard: true);
    expect(find.byKey(surface), findsNothing);
    final keyboardTop = 640 - 250;
    expect(
      tester.getBottomLeft(find.byKey(const ValueKey('content'))).dy,
      keyboardTop,
    );

    await pumpWithInsets(keyboard: false);
    expect(tester.getCenter(find.byKey(pill)).dx, tester.getCenter(tab(2)).dx);
    expect(tester.takeException(), isNull);
  });

  testWidgets('centers the bar at a capped width in landscape', (tester) async {
    await tester.binding.setSurfaceSize(const Size(850, 390));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: Scaffold(
          bottomNavigationBar: AppBottomNavigation(
            selectedIndex: 4,
            onSelected: (_) {},
          ),
        ),
      ),
    );
    final bar = tester.getRect(find.byKey(surface));
    expect(bar.width, 480);
    expect(bar.center.dx, 425);
    expect(tester.getCenter(find.byKey(pill)).dx, tester.getCenter(tab(4)).dx);
  });

  testWidgets('five labels fit on one line at 360 dp with the app font', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: Scaffold(
          bottomNavigationBar: AppBottomNavigation(
            selectedIndex: 2,
            onSelected: (_) {},
          ),
        ),
      ),
    );
    for (final (_, label) in AppBottomNavigation.destinations) {
      expect(tester.getSize(find.text(label)).height, lessThan(20));
    }
  });
}
