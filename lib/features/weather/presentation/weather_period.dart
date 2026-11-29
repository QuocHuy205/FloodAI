import 'weather_format.dart';

enum WeatherPeriod { dawn, morning, noon, afternoon, sunset, night, unknown }

/// Approximate local clock boundaries, not astronomical sunrise/sunset.
/// Minutes after midnight; callers may supply regional configuration.
class WeatherPeriodHours {
  const WeatherPeriodHours({
    this.dawn = 360,
    this.morning = 420,
    this.noon = 660,
    this.afternoon = 840,
    this.sunset = 1020,
    this.night = 1080,
  }) : assert(0 <= dawn && dawn < morning),
       assert(morning < noon && noon < afternoon),
       assert(afternoon < sunset && sunset < night),
       assert(night <= 1440);

  final int dawn, morning, noon, afternoon, sunset, night;
}

/// Follows the observation instant in the area's zone, never the device clock.
/// isDay is authoritative: no sun at night, even if clock fallback disagrees.
/// The current backend has no sunrise/sunset fields; no such values are invented.
WeatherPeriod weatherPeriod({
  required DateTime? validAt,
  required String? timeZone,
  bool? isDay,
  WeatherPeriodHours hours = const WeatherPeriodHours(),
}) {
  if (isDay == false) return WeatherPeriod.night;
  final local = validAt != null && timeZone != null
      ? WeatherFormat.tryLocal(validAt, timeZone)
      : null;
  if (local == null) {
    return isDay == true ? WeatherPeriod.noon : WeatherPeriod.unknown;
  }
  final minute = local.hour * 60 + local.minute;
  if (minute < hours.dawn || minute >= hours.night) {
    // API daylight wins over approximate boundaries; avoid a moon at daytime.
    return isDay == true ? WeatherPeriod.noon : WeatherPeriod.night;
  }
  if (minute < hours.morning) return WeatherPeriod.dawn;
  if (minute < hours.noon) return WeatherPeriod.morning;
  if (minute < hours.afternoon) return WeatherPeriod.noon;
  if (minute < hours.sunset) return WeatherPeriod.afternoon;
  return WeatherPeriod.sunset;
}
