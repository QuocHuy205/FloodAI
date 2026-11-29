import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flood_ai/features/weather/models/weather.dart';
import 'package:flood_ai/features/weather/presentation/sky_weather_motion.dart';
import 'package:flood_ai/features/weather/presentation/weather_period.dart';
import 'package:flood_ai/features/weather/views/widgets/weather_background.dart';

void main() {
  test('rain density follows intensity, unsupported/clear stays static', () {
    expect(SkyMotionProfile.forScene(WeatherScene.drizzle).rain, 28);
    expect(SkyMotionProfile.forScene(WeatherScene.rainy).rain, 64);
    expect(SkyMotionProfile.forScene(WeatherScene.heavyRain).rain, 112);
    expect(SkyMotionProfile.forScene(WeatherScene.storm).rain, 128);
    expect(SkyMotionProfile.forScene(WeatherScene.rainyNight).rain, 64);
    expect(SkyMotionProfile.forScene(WeatherScene.cloudy).clouds, true);
    expect(SkyMotionProfile.forScene(WeatherScene.neutral).hasMotion, false);
    expect(SkyMotionProfile.forScene(WeatherScene.night).hasMotion, false);
  });

  testWidgets('cloud/rain ticks stop for tab, reduced motion and background', (
    tester,
  ) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
    Widget host({
      bool enabled = true,
      bool reduced = false,
      WeatherScene scene = WeatherScene.rainy,
    }) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(390, 844),
          disableAnimations: reduced,
        ),
        child: TickerMode(
          enabled: enabled,
          child: WeatherBackground(
            scene: scene,
            period: WeatherPeriod.noon,
            animate: true,
            child: const SizedBox(height: 600, width: 390),
          ),
        ),
      ),
    );
    await tester.pumpWidget(host());
    await tester.pump(const Duration(milliseconds: 20));
    final state = tester.state<SkyWeatherMotionState>(
      find.byType(SkyWeatherMotion),
    );
    expect(state.isAnimating, true);
    await tester.pump(const Duration(seconds: 2));
    expect(state.phase, greaterThan(0));
    expect(
      find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is RainStreakPainter,
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(host(enabled: false));
    await tester.pump();
    expect(state.isAnimating, false);
    final paused = state.phase;
    await tester.pump(const Duration(seconds: 3));
    expect(state.phase, paused);

    await tester.pumpWidget(host(reduced: true));
    await tester.pump();
    expect(state.isAnimating, false);
    expect(
      find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is RainStreakPainter,
      ),
      findsNothing,
    );

    await tester.pumpWidget(host());
    await tester.pump();
    expect(state.isAnimating, true);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    await tester.pump();
    expect(state.isAnimating, false);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();
    expect(state.isAnimating, true);

    await tester.pumpWidget(host(scene: WeatherScene.cloudy));
    await tester.pump();
    expect(state.isAnimating, true);
    expect(
      find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is RainStreakPainter,
      ),
      findsNothing,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('covered route pauses and pop resumes sky motion', (
    tester,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        home: const WeatherBackground(
          scene: WeatherScene.cloudy,
          period: WeatherPeriod.noon,
          animate: true,
          child: SizedBox(height: 600, width: 390),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 20));
    final state = tester.state<SkyWeatherMotionState>(
      find.byType(SkyWeatherMotion),
    );
    expect(state.isAnimating, true);
    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Khu vực')),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(state.isAnimating, false);
    navigator.currentState!.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(state.isAnimating, true);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
