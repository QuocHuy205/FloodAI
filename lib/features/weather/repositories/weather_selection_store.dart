import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class WeatherSelection {
  const WeatherSelection.device() : automatic = true, areaCode = null;
  const WeatherSelection.manual(this.areaCode) : automatic = false;
  final bool automatic;
  final String? areaCode;
}

abstract interface class WeatherSelectionStore {
  Future<WeatherSelection?> read();
  Future<void> write(WeatherSelection value);
}

class SecureWeatherSelectionStore implements WeatherSelectionStore {
  static const _key = 'floodai.weather_selection.v1';
  final _storage = const FlutterSecureStorage();
  @override
  Future<WeatherSelection?> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    final data = jsonDecode(raw) as Map<String, dynamic>;
    if (data['mode'] == 'device') return const WeatherSelection.device();
    if (data['mode'] == 'manual' && data['areaCode'] is String) {
      return WeatherSelection.manual(data['areaCode'] as String);
    }
    throw const FormatException('Invalid weather selection');
  }

  @override
  Future<void> write(WeatherSelection value) => _storage.write(
    key: _key,
    value: jsonEncode({
      'mode': value.automatic ? 'device' : 'manual',
      if (!value.automatic) 'areaCode': value.areaCode,
    }),
  );
}

class MemoryWeatherSelectionStore implements WeatherSelectionStore {
  WeatherSelection? value;
  @override
  Future<WeatherSelection?> read() async => value;
  @override
  Future<void> write(WeatherSelection next) async {
    value = next;
  }
}
