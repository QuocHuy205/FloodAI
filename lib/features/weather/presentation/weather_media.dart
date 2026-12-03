import '../models/weather.dart';
import 'weather_period.dart';

/// Bundled, licensed footage. These scenes illustrate weather, not local cameras.
class WeatherMedia {
  const WeatherMedia(this.poster, {this.video, this.isNight = false});
  final String poster;
  final String? video;
  final bool isNight;

  /// Full-frame sky illustrations. No landscape footage in the active catalog.
  static WeatherMedia forSky(WeatherScene scene, WeatherPeriod period) {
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
    return WeatherMedia(
      'assets/weather/sky_v2/${name}_${selected.name}.png',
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

  static WeatherMedia forMobileSky(WeatherScene scene, WeatherPeriod period) {
    final poster = forSky(scene, period);
    final daylight = switch (period) {
      WeatherPeriod.morning ||
      WeatherPeriod.noon ||
      WeatherPeriod.afternoon => true,
      _ => false,
    };
    final clip = switch (scene) {
      WeatherScene.partlyCloudy when daylight => 'mobile_partly_day',
      WeatherScene.cloudy ||
      WeatherScene.overcast ||
      WeatherScene.drizzle ||
      WeatherScene.rainy ||
      WeatherScene.heavyRain ||
      WeatherScene.storm when daylight => 'mobile_overcast_day',
      WeatherScene.partlyCloudyNight ||
      WeatherScene.cloudyNight => 'mobile_cloudy_night',
      _ => null,
    };
    return WeatherMedia(
      clip == null ? poster.poster : 'assets/weather/posters/$clip.jpg',
      isNight: poster.isNight,
      video: clip == null ? null : 'assets/weather/motion/$clip.mp4',
    );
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
