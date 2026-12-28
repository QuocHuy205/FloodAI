import 'package:flood_ai/shared/widgets/web_page_scroll.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<ScrollPosition> page(
    WidgetTester tester, {
    bool reduced = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.windows),
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: WebPageScroll(
            child: ListView.builder(
              itemExtent: 80,
              itemCount: 50,
              itemBuilder: (_, index) => Text('Row $index'),
            ),
          ),
        ),
      ),
    );
    return tester.state<ScrollableState>(find.byType(Scrollable)).position;
  }

  Future<void> wheel(WidgetTester tester, double delta) async {
    await tester.sendEventToBinding(
      PointerScrollEvent(
        position: const Offset(220, 280),
        scrollDelta: Offset(0, delta),
      ),
    );
    await tester.pump();
  }

  testWidgets('Coarse wheel steps ease, accumulate and stop at the edge', (
    tester,
  ) async {
    final position = await page(tester);
    await wheel(tester, 110);
    await tester.pump(const Duration(milliseconds: 40));
    expect(position.pixels, inExclusiveRange(0, 110));
    await wheel(tester, 120);
    await wheel(tester, 120);
    await tester.pumpAndSettle();
    expect(position.pixels, closeTo(350, .01));
    await wheel(tester, -1000);
    await tester.pumpAndSettle();
    expect(position.pixels, 0);
  });

  testWidgets('Reversing and jumping discard pending wheel distance', (
    tester,
  ) async {
    final position = await page(tester);
    position.jumpTo(400);
    await wheel(tester, 240);
    await tester.pump(const Duration(milliseconds: 35));
    final pivot = position.pixels;
    await wheel(tester, -100);
    await tester.pumpAndSettle();
    expect(position.pixels, closeTo(pivot - 100, .01));
    await wheel(tester, 180);
    position.jumpTo(20);
    await wheel(tester, 100);
    await tester.pumpAndSettle();
    expect(position.pixels, closeTo(120, .01));
  });

  testWidgets('Precise input and reduced motion do not add inertia', (
    tester,
  ) async {
    final position = await page(tester);
    await wheel(tester, 9.5);
    expect(position.pixels, 9.5);
    await wheel(tester, 100);
    await tester.pump(const Duration(milliseconds: 35));
    final pivot = position.pixels;
    await wheel(tester, 3);
    await tester.pumpAndSettle();
    expect(position.pixels, closeTo(pivot + 3, .01));
    final reduced = await page(tester, reduced: true);
    final start = reduced.pixels;
    await wheel(tester, 120);
    expect(reduced.pixels, start + 120);
    expect(reduced.isScrollingNotifier.value, isFalse);
  });
}
