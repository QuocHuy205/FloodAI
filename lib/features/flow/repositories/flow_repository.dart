import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../models/flow.dart';

class FlowRepository {
  FlowRepository(this.api);
  final ApiClient api;
  Future<List<FlowBasin>> basins({String? areaCode}) async => objects(
    await api.request('GET', 'river-basins', query: {'areaCode': areaCode}),
    FlowBasin.fromJson,
  );
  Future<List<FlowLocation>> locations({String? areaCode}) async => objects(
    await api.request(
      'GET',
      'forecast-locations',
      query: {'areaCode': areaCode},
    ),
    FlowLocation.fromJson,
  );
  Future<String> areaMapping(String code) async => object(
    await api.request('GET', 'areas/${flowCode(code)}/hydrology'),
  ).text('mappingStatus');
  Future<FlowForecast> forecast(String code) async {
    final result = FlowForecast.fromJson(
      object(await api.request('GET', 'flow-forecasts/${flowCode(code)}')),
    );
    if (result.code != code) {
      throw const FormatException('Forecast identity mismatch');
    }
    return result;
  }

  Future<List<FlowFollow>> follows() async => objects(
    object(
      await api.request('GET', 'me/follows', authenticated: true),
    )['forecasts'],
    FlowFollow.fromJson,
  );
  Future<void> setFollow(String type, String code, bool follow) {
    if (type != 'BASIN' && type != 'FORECAST_LOCATION') {
      throw ArgumentError.value(type);
    }
    return api.request(
      follow ? 'PUT' : 'DELETE',
      'me/follows/$type/${flowCode(code)}',
      authenticated: true,
    );
  }
}
