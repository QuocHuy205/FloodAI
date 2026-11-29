import 'package:flutter_test/flutter_test.dart';
import 'package:flood_ai/features/weather/presentation/weather_period.dart';

void main() {
  WeatherPeriod at(int hour, int minute, {bool? day}) => weatherPeriod(
    validAt: DateTime.utc(2026, 11, 28, hour - 7, minute),
    timeZone: 'Asia/Ho_Chi_Minh',
    isDay: day,
  );

  test(
    'all six periods follow observation local time, including boundaries',
    () {
      expect(at(5, 59), WeatherPeriod.night);
      expect(at(6, 0), WeatherPeriod.dawn);
      expect(at(6, 59), WeatherPeriod.dawn);
      expect(at(7, 0), WeatherPeriod.morning);
      expect(at(10, 59), WeatherPeriod.morning);
      expect(at(11, 0), WeatherPeriod.noon);
      expect(at(13, 59), WeatherPeriod.noon);
      expect(at(14, 0), WeatherPeriod.afternoon);
      expect(at(16, 59), WeatherPeriod.afternoon);
      expect(at(17, 0), WeatherPeriod.sunset);
      expect(at(17, 59), WeatherPeriod.sunset);
      expect(at(18, 0), WeatherPeriod.night);
      expect(at(23, 59), WeatherPeriod.night);
    },
  );

  test('API night/day wins over approximate clock boundaries', () {
    expect(at(9, 0, day: false), WeatherPeriod.night);
    expect(at(19, 0, day: true), WeatherPeriod.noon);
    expect(at(6, 30, day: true), WeatherPeriod.dawn);
  });

  test('unknown timezone never treats UTC or device clock as local', () {
    for (final zone in [null, 'invalid/zone']) {
      expect(
        weatherPeriod(validAt: DateTime.utc(2026), timeZone: zone),
        WeatherPeriod.unknown,
      );
      expect(
        weatherPeriod(
          validAt: DateTime.utc(2026),
          timeZone: zone,
          isDay: false,
        ),
        WeatherPeriod.night,
      );
      expect(
        weatherPeriod(validAt: null, timeZone: zone, isDay: true),
        WeatherPeriod.noon,
      );
    }
  });

  test('clock fallback boundaries can be configured regionally', () {
    const hours = WeatherPeriodHours(
      dawn: 330,
      morning: 390,
      noon: 630,
      afternoon: 810,
      sunset: 990,
      night: 1110,
    );
    expect(
      weatherPeriod(
        validAt: DateTime.utc(2026, 11, 28, 11, 15),
        timeZone: 'Asia/Ho_Chi_Minh',
        hours: hours,
      ),
      WeatherPeriod.sunset,
    );
    expect(
      weatherPeriod(
        validAt: DateTime.utc(2026, 11, 28, 22, 45),
        timeZone: 'Asia/Ho_Chi_Minh',
        hours: hours,
      ),
      WeatherPeriod.dawn,
    );
  });
}
