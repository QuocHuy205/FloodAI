import '../../../core/network/json.dart';
import '../presentation/weather_format.dart';

class CurrentWeather {
  CurrentWeather.fromJson(Json j)
    : areaId = j.integer('areaId'),
      areaName = j.text('areaName'),
      source = j.text('source'),
      sourceUrl = j.text('sourceUrl'),
      timeZone = j.text('timeZone'),
      dataOrigin = j.text('dataOrigin'),
      intervalSeconds = j.optionalInt('intervalSeconds'),
      validAt = j.instant('validAt'),
      fetchedAt = j.instant('fetchedAt'),
      temperature = j.optionalNumber('temperatureC'),
      apparentTemperature = j.optionalNumber('apparentTemperatureC'),
      humidity = j.optionalNumber('relativeHumidityPercent'),
      precipitation = j.optionalNumber('precipitationMm'),
      windSpeed = j.optionalNumber('windSpeedKmh'),
      windDirection = j.optionalNumber('windDirectionDegrees'),
      code = j.optionalInt('weatherCode'),
      isDay = j['isDay'] as bool?,
      isStale = j['isStale'] as bool?;
  final int? intervalSeconds;
  final int areaId;
  final String areaName, source, sourceUrl, timeZone, dataOrigin;
  final DateTime validAt, fetchedAt;
  final double? temperature,
      apparentTemperature,
      humidity,
      precipitation,
      windSpeed,
      windDirection;
  final int? code;
  final bool? isDay, isStale;
}

class HourlyWeather {
  HourlyWeather.fromJson(Json j)
    : validAt = j.instant('validAt'),
      temperature = j.optionalNumber('temperatureC'),
      precipitation = j.optionalNumber('precipitationMm'),
      probability = j.optionalNumber('precipitationProbabilityPercent'),
      humidity = j.optionalNumber('relativeHumidityPercent'),
      windSpeed = j.optionalNumber('windSpeedKmh'),
      code = j.optionalInt('weatherCode');
  final DateTime validAt;
  final double? temperature, precipitation, probability, humidity, windSpeed;
  final int? code;
}

class DailyWeather {
  DailyWeather.fromJson(Json j)
    : date = j.text('date'),
      min = j.optionalNumber('minTemperatureC'),
      max = j.optionalNumber('maxTemperatureC'),
      precipitation = j.optionalNumber('precipitationMm'),
      probability = j.optionalNumber('maxPrecipitationProbabilityPercent'),
      code = j.optionalInt('weatherCode');
  final String date;
  final double? min, max, precipitation, probability;
  final int? code;
}

class WeatherForecast {
  WeatherForecast.fromJson(Json j)
    : areaId = j.integer('areaId'),
      source = j.text('source'),
      sourceUrl = j.text('sourceUrl'),
      timeZone = j.text('timeZone'),
      fetchedAt = j.instant('fetchedAt'),
      hourly = objects(j['hourly'], HourlyWeather.fromJson),
      daily = objects(j['daily'], DailyWeather.fromJson),
      isStale = j['isStale'] as bool?;
  final int areaId;
  final String source, sourceUrl, timeZone;
  final DateTime fetchedAt;
  final List<HourlyWeather> hourly;
  final List<DailyWeather> daily;
  final bool? isStale;
}

enum WeatherScene {
  sunny,
  partlyCloudy,
  cloudy,
  overcast,
  drizzle,
  rainy,
  heavyRain,
  storm,
  fog,
  night,
  partlyCloudyNight,
  cloudyNight,
  overcastNight,
  drizzleNight,
  rainyNight,
  heavyRainNight,
  stormNight,
  fogNight,
  neutral,
  neutralNight,
}

/// WMO code first; local-hour fallback is only used when the API omits isDay.
WeatherScene weatherScene(
  int? code,
  bool? isDay, {
  DateTime? validAt,
  String? timeZone,
}) {
  final local = validAt != null && timeZone != null
      ? WeatherFormat.tryLocal(validAt, timeZone)
      : null;
  final day =
      isDay ?? (local == null ? null : local.hour >= 6 && local.hour < 18);
  if (day == null) return WeatherScene.neutral;
  if (!day) {
    return switch (code) {
      0 => WeatherScene.night,
      1 => WeatherScene.partlyCloudyNight,
      2 => WeatherScene.cloudyNight,
      3 => WeatherScene.overcastNight,
      45 || 48 => WeatherScene.fogNight,
      51 || 53 || 55 || 56 || 57 || 61 || 80 => WeatherScene.drizzleNight,
      63 || 66 || 81 => WeatherScene.rainyNight,
      65 || 67 || 82 => WeatherScene.heavyRainNight,
      95 || 96 || 99 => WeatherScene.stormNight,
      _ => WeatherScene.neutralNight,
    };
  }
  return switch (code) {
    0 => WeatherScene.sunny,
    1 => WeatherScene.partlyCloudy,
    2 => WeatherScene.cloudy,
    3 => WeatherScene.overcast,
    45 || 48 => WeatherScene.fog,
    51 || 53 || 55 || 56 || 57 || 61 || 80 => WeatherScene.drizzle,
    63 || 66 || 81 => WeatherScene.rainy,
    65 || 67 || 82 => WeatherScene.heavyRain,
    95 || 96 || 99 => WeatherScene.storm,
    _ => WeatherScene.neutral,
  };
}
