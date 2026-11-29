import '../../../core/network/json.dart';

class Area {
  Area.fromJson(Json json)
    : id = json.integer('id'),
      parentId = json.optionalInt('parentId'),
      code = json.text('code'),
      name = json.text('name'),
      level = json.text('level'),
      latitude = json.optionalNumber('weatherLatitude'),
      longitude = json.optionalNumber('weatherLongitude');
  final int id;
  final int? parentId;
  final String code, name, level;
  final double? latitude, longitude;
  bool get supportsWeather => latitude != null && longitude != null;
}
