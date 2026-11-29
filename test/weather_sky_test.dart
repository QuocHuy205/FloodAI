import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flood_ai/features/weather/models/weather.dart';
import 'package:flood_ai/features/weather/presentation/weather_media.dart';
import 'package:flood_ai/features/weather/presentation/weather_period.dart';
import 'package:flood_ai/features/weather/views/widgets/weather_background.dart';

void main() {
  test('all sixty sky assets exist and have portrait native dimensions', () {
    final paths = <String>{};
    for (final scene in WeatherScene.values) {
      for (final period in WeatherPeriod.values) {
        final media = WeatherMedia.forSky(scene, period);
        final bytes = File(media.poster).readAsBytesSync();
        expect(bytes.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
        final width =
            (bytes[16] << 24) |
            (bytes[17] << 16) |
            (bytes[18] << 8) |
            bytes[19];
        final height =
            (bytes[20] << 24) |
            (bytes[21] << 16) |
            (bytes[22] << 8) |
            bytes[23];
        expect(height / width, closeTo(16 / 9, .01));
        // Native tool output limitation recorded in docs; never upscale.
        expect(width, greaterThanOrEqualTo(941));
        expect(height, greaterThanOrEqualTo(1672));
        expect(media.video, isNull);
        paths.add(media.poster);
      }
    }
    expect(paths.length, 60);
  });

  test(
    'night scenes cannot show a daylight image even with conflicting period',
    () {
      expect(
        WeatherMedia.forSky(WeatherScene.rainyNight, WeatherPeriod.noon).poster,
        endsWith('rain_night.png'),
      );
      expect(
        WeatherMedia.forSky(WeatherScene.night, WeatherPeriod.morning).isNight,
        true,
      );
      expect(
        WeatherMedia.forSky(WeatherScene.neutral, WeatherPeriod.unknown).poster,
        endsWith('neutral_noon.png'),
      );
      expect(
        WeatherMedia.forSky(WeatherScene.heavyRain, WeatherPeriod.noon).poster,
        endsWith('heavy_rain_noon.png'),
      );
      expect(
        WeatherMedia.forSky(WeatherScene.storm, WeatherPeriod.noon).poster,
        endsWith('storm_noon.png'),
      );
    },
  );

  testWidgets(
    'changing local period replaces poster without opening a decoder',
    (tester) async {
      Widget host(WeatherPeriod period, {Key? key}) => MaterialApp(
        home: WeatherBackground(
          key: key,
          scene: WeatherScene.sunny,
          period: period,
          animate: true,
          motionFactory: (_) =>
              throw StateError('Static sky must not open video'),
          child: const SizedBox(height: 600, width: 390),
        ),
      );
      await tester.pumpWidget(host(WeatherPeriod.morning));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('assets/weather/sky_v2/clear_morning.png')),
        findsOneWidget,
      );
      await tester.pumpWidget(host(WeatherPeriod.sunset));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('assets/weather/sky_v2/clear_sunset.png')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('assets/weather/sky_v2/clear_morning.png')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
