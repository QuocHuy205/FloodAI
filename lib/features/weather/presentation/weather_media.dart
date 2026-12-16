import '../models/weather.dart';
import 'weather_period.dart';

/// Bundled illustrations for the current weather.
class WeatherMedia {
  const WeatherMedia(this.poster, {this.video, this.isNight = false});
  final String poster;
  final String? video;
  final bool isNight;

  static WeatherMedia forSky(WeatherScene scene, WeatherPeriod period) =>
      _sky(scene, period);

  static WeatherMedia forMobileSky(WeatherScene scene, WeatherPeriod period) =>
      _sky(scene, period, animated: true);

  static String forMobileAreaPoster(WeatherScene scene, WeatherPeriod period) {
    final daylight =
        period == WeatherPeriod.morning ||
        period == WeatherPeriod.noon ||
        period == WeatherPeriod.afternoon;
    final photo = switch (scene) {
      WeatherScene.sunny when daylight => 'clear_day',
      WeatherScene.partlyCloudy when daylight => 'mobile_partly_day',
      WeatherScene.cloudy || WeatherScene.rainy when daylight => 'cloudy_day',
      WeatherScene.overcast when daylight => 'overcast_day',
      WeatherScene.drizzle when daylight => 'partly_day',
      WeatherScene.heavyRain when daylight => 'mobile_overcast_day',
      WeatherScene.storm when daylight => 'storm_day',
      WeatherScene.fog when daylight => 'fog_day',
      WeatherScene.partlyCloudyNight => 'partly_night',
      WeatherScene.cloudyNight ||
      WeatherScene.drizzleNight => 'mobile_cloudy_night',
      WeatherScene.overcastNight ||
      WeatherScene.rainyNight ||
      WeatherScene.heavyRainNight ||
      WeatherScene.stormNight => 'overcast_night',
      _ => null,
    };
    return photo == null
        ? forSky(scene, period).poster
        : 'assets/weather/posters/$photo.jpg';
  }

  static WeatherMedia _sky(
    WeatherScene scene,
    WeatherPeriod period, {
    bool animated = false,
  }) {
    final (name, night) = switch (scene) {
      WeatherScene.sunny => ('clear', false),
      WeatherScene.night => ('clear', true),
      WeatherScene.partlyCloudy => ('partly', false),
      WeatherScene.partlyCloudyNight => ('partly', true),
      WeatherScene.cloudy => ('cloudy', false),
      WeatherScene.cloudyNight => ('cloudy', true),
      WeatherScene.overcast => ('overcast', false),
      WeatherScene.overcastNight => ('overcast', true),
      WeatherScene.drizzle => ('drizzle', false),
      WeatherScene.drizzleNight => ('drizzle', true),
      WeatherScene.rainy => ('rain', false),
      WeatherScene.rainyNight => ('rain', true),
      WeatherScene.heavyRain => ('heavy_rain', false),
      WeatherScene.heavyRainNight => ('heavy_rain', true),
      WeatherScene.storm => ('storm', false),
      WeatherScene.stormNight => ('storm', true),
      WeatherScene.fog => ('fog', false),
      WeatherScene.fogNight => ('fog', true),
      WeatherScene.neutral => ('neutral', false),
      WeatherScene.neutralNight => ('neutral', true),
    };
    final selected = night
        ? WeatherPeriod.night
        : period == WeatherPeriod.unknown
        ? WeatherPeriod.noon
        : period;
    final id = '${name}_${selected.name}';
    final hasVideo =
        animated &&
        name != 'neutral' &&
        (night || period != WeatherPeriod.unknown);
    final correctedNight =
        animated && (id == 'partly_night' || id == 'overcast_night');
    return WeatherMedia(
      correctedNight
          ? 'assets/weather/posters/sky_$id.jpg'
          : 'assets/weather/sky_v2/$id.png',
      video: hasVideo ? 'assets/weather/motion/sky_$id.mp4' : null,
      isNight: selected == WeatherPeriod.night,
    );
  }

  static WeatherMedia forWebSky(WeatherScene scene, WeatherPeriod period) {
    final poster = forSky(scene, period);
    final daytime =
        period == WeatherPeriod.morning ||
        period == WeatherPeriod.noon ||
        period == WeatherPeriod.afternoon;
    final video = switch (scene) {
      WeatherScene.partlyCloudy when daytime => 'weather/sun.mp4',
      WeatherScene.cloudy when daytime =>
        'assets/weather/motion/cloudy_day.mp4',
      WeatherScene.overcast ||
      WeatherScene.storm when daytime => 'weather/clouds.mp4',
      WeatherScene.partlyCloudyNight =>
        'assets/weather/motion/partly_night.mp4',
      _ => null,
    };
    return WeatherMedia(poster.poster, isNight: poster.isNight, video: video);
  }

  static WeatherMedia forScene(WeatherScene scene) {
    final (name, night) = switch (scene) {
      WeatherScene.sunny => ('clear_day', false),
      WeatherScene.partlyCloudy => ('partly_day', false),
      WeatherScene.cloudy => ('cloudy_day', false),
      WeatherScene.overcast => ('storm_day', false),
      WeatherScene.drizzle => ('drizzle_day', false),
      WeatherScene.rainy => ('rain_day', false),
      WeatherScene.heavyRain || WeatherScene.storm => ('heavy_day', false),
      WeatherScene.fog => ('fog_day', false),
      WeatherScene.partlyCloudyNight => ('partly_night', true),
      WeatherScene.cloudyNight ||
      WeatherScene.overcastNight => ('overcast_night', true),
      WeatherScene.drizzleNight => ('drizzle_night', true),
      WeatherScene.rainyNight => ('rain_night', true),
      WeatherScene.heavyRainNight ||
      WeatherScene.stormNight => ('heavy_night', true),
      WeatherScene.fogNight => ('fog_night', true),
      WeatherScene.night => ('clear_night', true),
      WeatherScene.neutralNight => ('neutral_night', true),
      WeatherScene.neutral => ('neutral_day', false),
    };
    if (name == 'clear_night') {
      return const WeatherMedia('assets/weather/night.jpg', isNight: true);
    }
    if (name == 'neutral_night') {
      return const WeatherMedia(
        'assets/weather/posters/overcast_night.jpg',
        isNight: true,
      );
    }
    if (name == 'neutral_day') {
      return const WeatherMedia('assets/weather/cloudy.jpg');
    }
    return WeatherMedia(
      'assets/weather/posters/$name.jpg',
      video: 'assets/weather/motion/$name.mp4',
      isNight: night,
    );
  }
}
