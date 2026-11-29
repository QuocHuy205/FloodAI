import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../models/area.dart';
import '../../../core/location/device_location.dart';
import '../models/followed_area.dart';

class AreasRepository {
  AreasRepository(this._api);
  final ApiClient _api;
  Future<AreaLocationResolution> resolveLocation(
    DevicePosition position,
  ) async {
    final value = object(
      await _api.request(
        'GET',
        'areas/resolve-location',
        query: {
          'latitude': position.latitude,
          'longitude': position.longitude,
          'accuracyMeters': position.accuracyMeters,
        },
      ),
    );
    return AreaLocationResolution.fromJson(value);
  }

  Future<List<Area>> list({String? search, bool weatherOnly = false}) async =>
      objects(
        await _api.request(
          'GET',
          'areas',
          query: {'search': search, 'hasWeatherLocation': weatherOnly},
        ),
        Area.fromJson,
      );
  Future<List<FollowedArea>> followed() async => objects(
    await _api.request('GET', 'me/followed-areas', authenticated: true),
    FollowedArea.fromJson,
  );
  Future<void> follow(int id) =>
      _api.request('PUT', 'me/followed-areas/$id', authenticated: true);
  Future<void> unfollow(int id) =>
      _api.request('DELETE', 'me/followed-areas/$id', authenticated: true);
}

class AreaLocationResolution {
  AreaLocationResolution.fromJson(Json value)
    : status = value.text('status'),
      source = value.text('source'),
      area = value['area'] == null
          ? null
          : Area.fromJson(object(value['area'])) {
    if ((status == 'MATCHED') != (area != null) ||
        (area != null && !area!.supportsWeather)) {
      throw const FormatException('Invalid area resolution');
    }
  }
  final String status, source;
  final Area? area;
}
