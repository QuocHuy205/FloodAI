import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flood_ai/features/weather/models/weather.dart';
import 'package:flood_ai/features/weather/presentation/mobile_weather_atmosphere.dart';
import 'package:flood_ai/features/weather/presentation/weather_media.dart';
import 'package:flood_ai/features/weather/presentation/weather_motion.dart';
import 'package:flood_ai/features/weather/presentation/weather_period.dart';
import 'package:flood_ai/features/weather/views/widgets/weather_background.dart';

class FakeMotion extends WeatherMotion {
  FakeMotion(this.asset, {this.pending, this.failInitialize = false});
  final String asset;
  final Completer<void>? pending;
  final bool failInitialize;
  bool initialized = false, broken = false, playing = false, closed = false;
  static int active = 0, maximum = 0;
  @override
  bool get ready => initialized;
  @override
  bool get failed => broken;
  @override
  Size get size => const Size(540, 960);
  @override
  Future<void> initialize() async {
    if (pending != null) await pending!.future;
    if (failInitialize) throw StateError('decoder failed');
    initialized = true;
  }

  @override
  Future<void> play() async {
    if (!playing) {
      playing = true;
      active++;
      if (active > maximum) maximum = active;
    }
  }

  @override
  Future<void> pause() async {
    if (playing) {
      active--;
      playing = false;
    }
  }

  @override
  Future<void> close() async {
    await pause();
    closed = true;
    super.dispose();
  }

  void fail() {
    broken = true;
    notifyListeners();
  }

  @override
  Widget view() =>
      ColoredBox(key: ValueKey('video:$asset'), color: Colors.blue);
}

Widget host(
  WeatherScene scene,
  WeatherMotionFactory factory, {
  bool enabled = true,
  bool reduced = false,
  bool webHero = false,
  bool atmospheric = false,
  bool mobileSky = false,
  bool accessibleNavigation = false,
  Key? scope,
}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(800, 600),
      disableAnimations: reduced,
      accessibleNavigation: accessibleNavigation,
    ),
    child: TickerMode(
      enabled: enabled,
      child: SizedBox(
        height: 500,
        child: WeatherBackground(
          key: scope,
          scene: scene,
          webHero: webHero,
          atmospheric: atmospheric,
          assetOverride: atmospheric ? 'assets/weather/cloudy.jpg' : null,
          mobileSky: mobileSky,
          period: webHero || mobileSky ? WeatherPeriod.noon : null,
          animate: true,
          motionFactory: factory,
          child: const SizedBox(
            height: 500,
            width: 390,
            child: Text('Nội dung hiện tại'),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets(
    'Web atmospheric poster allows video and survives decode failure',
    (tester) async {
      final players = <FakeMotion>[];
      WeatherMotion factory(String path) {
        final video = FakeMotion(path);
        players.add(video);
        return video;
      }

      await tester.pumpWidget(
        host(WeatherScene.cloudy, factory, webHero: true, atmospheric: true),
      );
      await tester.pumpAndSettle();
      expect(players.single.playing, isTrue);
      players.single.fail();
      await tester.pumpAndSettle();
      expect(players.single.closed, isTrue);
      expect(find.byType(Image), findsOneWidget);
      await tester.pumpWidget(
        host(
          WeatherScene.partlyCloudy,
          factory,
          webHero: true,
          atmospheric: true,
          reduced: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(players, hasLength(1));
    },
  );

  test(
    'Android sky catalog resolves videos for every known sky and period',
    () {
      final clips = <String>{};
      for (final scene in WeatherScene.values) {
        for (final period in WeatherPeriod.values) {
          final media = WeatherMedia.forMobileSky(scene, period);
          expect(File(media.poster).existsSync(), true, reason: media.poster);
          if (media.video case final asset?) {
            expect(File(asset).existsSync(), true, reason: asset);
            clips.add(asset);
          }
        }
      }
      expect(clips, hasLength(54));
      expect(
        WeatherMedia.forMobileSky(
          WeatherScene.sunny,
          WeatherPeriod.sunset,
        ).video,
        'assets/weather/motion/sky_clear_sunset.mp4',
      );
      expect(
        WeatherMedia.forMobileSky(
          WeatherScene.rainyNight,
          WeatherPeriod.noon,
        ).video,
        'assets/weather/motion/sky_rain_night.mp4',
      );
      expect(
        WeatherMedia.forMobileSky(
          WeatherScene.drizzle,
          WeatherPeriod.noon,
        ).video,
        'assets/weather/motion/sky_drizzle_noon.mp4',
      );
      expect(
        WeatherMedia.forMobileSky(
          WeatherScene.neutral,
          WeatherPeriod.noon,
        ).video,
        isNull,
      );
      expect(mobileWeatherScene(WeatherScene.drizzle, 61), WeatherScene.rainy);
      expect(mobileWeatherScene(WeatherScene.rainy, 63), WeatherScene.rainy);
      expect(mobileWeatherScene(WeatherScene.storm, 95), WeatherScene.storm);
    },
  );

  testWidgets('Android keeps one weather effect through the video fade', (
    tester,
  ) async {
    final pending = Completer<void>();
    final players = <FakeMotion>[];
    Widget sky({bool reduced = false}) => host(
      WeatherScene.storm,
      (asset) {
        final motion = FakeMotion(asset, pending: pending);
        players.add(motion);
        return motion;
      },
      mobileSky: true,
      reduced: reduced,
    );
    await tester.pumpWidget(sky());
    await tester.pump();
    final effect = find.byType(MobileWeatherAtmosphere);
    final state = tester.state(effect);
    expect(players.single.playing, false);
    pending.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.state(effect), same(state));
    expect(players.single.playing, true);
    expect(
      find.byKey(ValueKey('video:${players.single.asset}')),
      findsOneWidget,
    );

    await tester.pumpWidget(sky(reduced: true));
    await tester.pumpAndSettle();
    expect(effect, findsNothing);
    expect(players.single.closed, true);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Android removes rain when the current sky clears', (
    tester,
  ) async {
    Widget sky(WeatherScene scene) =>
        host(scene, FakeMotion.new, mobileSky: true);

    await tester.pumpWidget(sky(WeatherScene.rainy));
    await tester.pump();
    expect(find.byType(MobileWeatherAtmosphere), findsOneWidget);

    await tester.pumpWidget(sky(WeatherScene.cloudy));
    await tester.pumpAndSettle();
    expect(find.byType(MobileWeatherAtmosphere), findsNothing);
  });

  testWidgets(
    'Web accessible navigation and motion preferences are independent',
    (tester) async {
      final created = <FakeMotion>[];
      Widget sky({bool reduced = false}) => host(
        WeatherScene.overcast,
        (asset) {
          final motion = FakeMotion(asset);
          created.add(motion);
          return motion;
        },
        webHero: true,
        accessibleNavigation: true,
        reduced: reduced,
      );

      await tester.pumpWidget(sky());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(created.single.asset, 'weather/clouds.mp4');
      expect(created.single.playing, isTrue);

      await tester.pumpWidget(sky(reduced: true));
      await tester.pumpAndSettle();
      expect(created.single.closed, isTrue);
      expect(
        find.byKey(const ValueKey('video:weather/clouds.mp4')),
        findsNothing,
      );
    },
  );

  test('WMO codes retain condition at night and rain intensity', () {
    expect(weatherScene(0, true), WeatherScene.sunny);
    expect(weatherScene(1, true), WeatherScene.partlyCloudy);
    expect(weatherScene(2, true), WeatherScene.cloudy);
    expect(weatherScene(3, true), WeatherScene.overcast);
    expect(weatherScene(61, true), WeatherScene.drizzle);
    expect(weatherScene(63, true), WeatherScene.rainy);
    expect(weatherScene(65, true), WeatherScene.heavyRain);
    expect(weatherScene(95, false), WeatherScene.stormNight);
    expect(weatherScene(61, false), WeatherScene.drizzleNight);
    expect(weatherScene(45, false), WeatherScene.fogNight);
    expect(weatherScene(3, false), WeatherScene.overcastNight);
    expect(weatherScene(999, false), WeatherScene.neutralNight);
    expect(weatherScene(71, true), WeatherScene.neutral);
    expect(weatherScene(null, null), WeatherScene.neutral);
  });
  test(
    'API day flag wins, otherwise use validAt in source zone, never device time',
    () {
      final night = DateTime.parse('2026-11-28T15:00:00Z');
      expect(
        weatherScene(0, null, validAt: night, timeZone: 'Asia/Ho_Chi_Minh'),
        WeatherScene.night,
      );
      expect(
        weatherScene(0, true, validAt: night, timeZone: 'Asia/Ho_Chi_Minh'),
        WeatherScene.sunny,
      );
      expect(
        weatherScene(
          65,
          null,
          validAt: DateTime.parse('2026-11-28T04:00:00Z'),
          timeZone: 'Asia/Ho_Chi_Minh',
        ),
        WeatherScene.heavyRain,
      );
      expect(
        weatherScene(0, null, validAt: night, timeZone: 'Invalid/Zone'),
        WeatherScene.neutral,
      );
      expect(weatherScene(0, null), WeatherScene.neutral);
    },
  );
  test(
    'every scene references existing bundled images and verified videos',
    () {
      for (final scene in WeatherScene.values) {
        final media = WeatherMedia.forScene(scene);
        expect(File(media.poster).existsSync(), true, reason: '$scene poster');
        if (media.video != null) {
          expect(File(media.video!).existsSync(), true, reason: '$scene video');
          expect(File(media.video!).lengthSync(), greaterThan(1000));
        }
      }
      expect(
        WeatherMedia.forScene(WeatherScene.drizzleNight).poster,
        isNot(WeatherMedia.forScene(WeatherScene.drizzle).poster),
      );
    },
  );

  tearDown(() {
    expect(FakeMotion.active, 0);
    FakeMotion.maximum = 0;
  });

  testWidgets('switching scenes disposes old player before starting another', (
    tester,
  ) async {
    final players = <FakeMotion>[];
    WeatherMotion factory(String asset) {
      final p = FakeMotion(asset);
      players.add(p);
      return p;
    }

    await tester.pumpWidget(host(WeatherScene.sunny, factory));
    await tester.pumpAndSettle();
    expect(players.single.playing, true);
    await tester.pumpWidget(host(WeatherScene.heavyRainNight, factory));
    await tester.pumpAndSettle();
    expect(players.first.closed, true);
    expect(players.last.asset, contains('heavy_night'));
    expect(FakeMotion.maximum, 1);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  testWidgets(
    'out of order decoder initialization never paints stale weather',
    (tester) async {
      final gate = Completer<void>(), players = <FakeMotion>[];
      WeatherMotion factory(String asset) {
        final p = FakeMotion(asset, pending: players.isEmpty ? gate : null);
        players.add(p);
        return p;
      }

      await tester.pumpWidget(host(WeatherScene.sunny, factory));
      await tester.pump();
      await tester.pumpWidget(host(WeatherScene.heavyRainNight, factory));
      gate.complete();
      await tester.pumpAndSettle();
      expect(players.first.closed, true);
      expect(
        find.byKey(ValueKey('video:${players.first.asset}')),
        findsNothing,
      );
      expect(
        find.byKey(ValueKey('video:${players.last.asset}')),
        findsOneWidget,
      );
      expect(FakeMotion.maximum, 1);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
  testWidgets(
    'hidden tab, background lifecycle and reduced motion release decoder',
    (tester) async {
      final players = <FakeMotion>[];
      WeatherMotion factory(String asset) {
        final p = FakeMotion(asset);
        players.add(p);
        return p;
      }

      await tester.pumpWidget(host(WeatherScene.rainy, factory));
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        host(WeatherScene.rainy, factory, enabled: false),
      );
      await tester.pumpAndSettle();
      expect(players.last.closed, true);
      await tester.pumpWidget(host(WeatherScene.rainy, factory));
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pumpAndSettle();
      expect(players.last.closed, true);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(players.last.playing, true);
      await tester.pumpWidget(host(WeatherScene.rainy, factory, reduced: true));
      await tester.pumpAndSettle();
      expect(players.last.closed, true);
      expect(find.byType(Image), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
  testWidgets('decode errors fall back to poster without changing content', (
    tester,
  ) async {
    final players = <FakeMotion>[];
    WeatherMotion factory(String asset) {
      final p = FakeMotion(asset);
      players.add(p);
      return p;
    }

    await tester.pumpWidget(host(WeatherScene.fog, factory));
    await tester.pumpAndSettle();
    players.last.fail();
    await tester.pumpAndSettle();
    expect(players.last.closed, true);
    expect(find.text('Nội dung hiện tại'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  testWidgets(
    'failed initialization and missing image keep neutral fallback usable',
    (tester) async {
      WeatherMotion factory(String asset) =>
          FakeMotion(asset, failInitialize: true);
      await tester.pumpWidget(host(WeatherScene.sunny, factory));
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(
        const MaterialApp(
          home: WeatherBackground(
            scene: WeatherScene.neutralNight,
            assetOverride: 'assets/weather/missing-file.jpg',
            child: Text('Vẫn đọc được'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Vẫn đọc được'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
  testWidgets(
    'area scope replacement never retains prior poster and keeps one player',
    (tester) async {
      final players = <FakeMotion>[];
      WeatherMotion factory(String asset) {
        final p = FakeMotion(asset);
        players.add(p);
        return p;
      }

      await tester.pumpWidget(
        host(WeatherScene.sunny, factory, scope: const ValueKey(1)),
      );
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        host(WeatherScene.neutral, factory, scope: const ValueKey(4)),
      );
      await tester.pumpAndSettle();
      expect(players.first.closed, true);
      expect(
        find.byKey(const ValueKey('assets/weather/posters/clear_day.jpg')),
        findsNothing,
      );
      expect(FakeMotion.maximum, 1);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
  testWidgets('covered weather route pauses playback and resumes on return', (
    tester,
  ) async {
    final navigator = GlobalKey<NavigatorState>(), players = <FakeMotion>[];
    WeatherMotion factory(String asset) {
      final p = FakeMotion(asset);
      players.add(p);
      return p;
    }

    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        home: WeatherBackground(
          scene: WeatherScene.rainy,
          animate: true,
          motionFactory: factory,
          child: const SizedBox(height: 400),
        ),
      ),
    );
    await tester.pumpAndSettle();
    unawaited(
      navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Chọn khu vực')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(players.last.closed, true);
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(players.last.playing, true);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
