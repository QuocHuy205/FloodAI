import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../models/weather.dart';

class WeatherRepository {
  WeatherRepository(this._api);
  final ApiClient _api;
  Future<CurrentWeather> current(int areaId) async => CurrentWeather.fromJson(
    object(
      await _api.request('GET', 'weather/current', query: {'areaId': areaId}),
    ),
  );
  Future<WeatherForecast> forecast(int areaId) async =>
      WeatherForecast.fromJson(
        object(
          await _api.request(
            'GET',
            'weather/forecast',
            query: {'areaId': areaId},
          ),
        ),
      );
}
