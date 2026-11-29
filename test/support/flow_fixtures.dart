import 'dart:convert';
import 'package:http/http.dart' as http;
import 'fixtures.dart';

Map<String, Object?> flowBasinJson([String code = 'vu_gia_thu_bon']) => {
  'code': code,
  'name': 'Vu Gia – Thu Bồn',
  'description': 'Lưu vực tham chiếu',
  'status': 'ACTIVE',
  'forecastAvailability': 'AVAILABLE',
};
Map<String, Object?> flowLocationJson([
  String code = 'nong_son',
  bool active = true,
]) => {
  'code': code,
  'name': code == 'nong_son' ? 'Nông Sơn' : 'Điểm chờ xác minh',
  'basinCode': 'vu_gia_thu_bon',
  'riverBranchCode': 'thu_bon',
  'status': active ? 'ACTIVE' : 'PENDING_VERIFICATION',
  'provider': 'OPEN_METEO',
  'modelVersion': 'glofas_v4',
  'gridVerificationStatus': active ? 'VERIFIED' : 'UNVERIFIED',
  'thresholdStatus': 'AVAILABLE',
  'availableCapabilities': active ? ['GLOFAS_DIRECT'] : [],
};
Map<String, Object?> flowForecastJson([
  String code = 'nong_son',
  bool stale = false,
]) => {
  'stationCode': code,
  'stationName': 'Nông Sơn',
  'basinCode': 'vu_gia_thu_bon',
  'source': 'OPEN_METEO',
  'sourceUrl': 'https://open-meteo.com/en/docs/flood-api',
  'dischargeUnit': 'm3/s',
  'dayBasis': 'GMT_PROVIDER_DAILY_LABEL',
  'modelVersion': 'glofas_v4',
  'fetchedAt': '2026-11-29T09:00:00Z',
  'isOfficialFloodWarning': false,
  'limitations': ['NO_VALIDATED_WATER_LEVEL_OR_OFFICIAL_ALERT'],
  'flowRiskReference': {'p90M3s': 152.0, 'p95M3s': 155.0, 'p99M3s': 160.0},
  'dailyForecasts': [
    for (var i = 0; i < 8; i++)
      {
        'targetDateUtc': DateTime.utc(
          2026,
          11,
          29,
        ).add(Duration(days: i)).toIso8601String().substring(0, 10),
        'dischargeM3s': 150.0 + i,
        'flowSignal': i >= 5
            ? 'HIGH_FLOW'
            : i >= 2
            ? 'ELEVATED_FLOW'
            : 'NORMAL_FLOW',
        'exceededThreshold': i >= 5
            ? 'P95'
            : i >= 2
            ? 'P90'
            : null,
        'flowSignalLabel': i >= 5
            ? 'Lưu lượng cao so với lịch sử mô hình'
            : i >= 2
            ? 'Lưu lượng cao hơn thông thường'
            : 'Trong khoảng thông thường',
      },
  ],
  'summary': {
    'summaryMessage': 'Lưu lượng theo mô hình',
    'peakDischargeM3s': 157.0,
    'peakDateUtc': '2026-12-06',
    'overallFlowSignal': 'HIGH_FLOW',
    'trend': 'RISING',
  },
  'dataQuality': {'status': 'VALID', 'isStale': stale},
};
http.Response flowReply(Object? value, [int code = 200]) =>
    jsonReply(jsonEncode(value), code);
http.Response flowTransport(http.Request request) {
  final path = request.url.path;
  if (path.endsWith('/river-basins')) return flowReply([flowBasinJson()]);
  if (path.endsWith('/forecast-locations')) {
    return flowReply([flowLocationJson(), flowLocationJson('kim_long', false)]);
  }
  if (path.endsWith('/flow-forecasts/nong_son')) {
    return flowReply(flowForecastJson());
  }
  if (path.endsWith('/me/follows')) {
    return flowReply({'areas': [], 'forecasts': []});
  }
  return flowReply({}, 404);
}
