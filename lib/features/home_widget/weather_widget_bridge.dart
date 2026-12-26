import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../areas/models/area.dart';
import '../flow/models/flow.dart';
import '../weather/models/weather.dart';

class WeatherWidgetBridge {
  static const _channel = MethodChannel('floodai/weather_widget');

  bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  void listen(Future<void> Function() onAreaAvailable) {
    if (!supported) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'areaAvailable') await onAreaAvailable();
    });
  }

  void dispose() {
    if (supported) _channel.setMethodCallHandler(null);
  }

  Future<({Area? area, FlowLocation? river})?> takeLaunch() async {
    if (!supported) return null;
    try {
      final json = await _channel.invokeMethod<String>('takeArea');
      if (json == null) return null;
      final payload = jsonDecode(json) as Map<String, dynamic>;
      if (payload['river'] case final Map<String, dynamic> point) {
        final location = FlowLocation.fromJson(point);
        return location.supported ? (area: null, river: location) : null;
      }
      if (payload.isEmpty) return (area: null, river: null);
      final area = Area.fromJson(payload);
      return (
        area: area.supportsWeather && area.id > 0 ? area : null,
        river: null,
      );
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<void> _send(
    Uri origin,
    String method,
    Map<String, Object?> snapshot,
  ) async {
    if (!supported) return;
    try {
      await _channel.invokeMethod<bool>(method, {
        'origin': origin.origin,
        'snapshot': jsonEncode(snapshot),
      });
    } on MissingPluginException {
      // Some hosts have no Android widget provider.
    } on PlatformException {
      // A launcher update must not affect the in-app forecast.
    }
  }

  Future<void> publish(Uri origin, CurrentWeather data) =>
      _send(origin, 'publish', {
        'areaId': data.areaId,
        'fetchedAtMs': data.fetchedAt.millisecondsSinceEpoch,
        'timeZone': data.timeZone,
        'temperatureC': data.temperature,
        'apparentTemperatureC': data.apparentTemperature,
        'weatherCode': data.code,
        'isDay': data.isDay,
        'isStale': data.isStale,
      });

  Future<void> publishForecast(Uri origin, WeatherForecast data) =>
      _send(origin, 'publishForecast', {
        'areaId': data.areaId,
        'fetchedAt': data.fetchedAt.toUtc().toIso8601String(),
        'timeZone': data.timeZone,
        'isStale': data.isStale,
        'hourly': [
          for (final hour in data.hourly)
            {
              'validAt': hour.validAt.toUtc().toIso8601String(),
              'temperatureC': hour.temperature,
              'weatherCode': hour.code,
              'precipitationProbabilityPercent': hour.probability,
              'precipitationMm': hour.precipitation,
            },
        ],
        'daily': [
          for (final day in data.daily)
            {
              'date': day.date,
              'minTemperatureC': day.min,
              'maxTemperatureC': day.max,
            },
        ],
      });

  Future<void> publishRiver(Uri origin, FlowForecast data) =>
      _send(origin, 'publishRiver', {
        'stationCode': data.code,
        'basinCode': data.basinCode,
        'fetchedAt': data.fetchedAt.toUtc().toIso8601String(),
        'dayBasis': data.dayBasis,
        'dischargeUnit': data.unit,
        'isOfficialFloodWarning': data.official,
        'dataQuality': {'isStale': data.stale},
        'summary': {
          'trend': data.summary?['trend'],
          'peakDateUtc': data.summary?['peakDateUtc'],
        },
        'dailyForecasts': [
          for (final day in data.days)
            {'targetDateUtc': day.date, 'dischargeM3s': day.discharge},
        ],
      });
}
