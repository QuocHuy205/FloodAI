import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flood_ai/core/session/token_store.dart';

class MemoryTokenStore implements TokenStore {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String token) async {
    value = token;
  }

  @override
  Future<void> clear() async {
    value = null;
  }
}

const accountJson = {
  'id': 7,
  'email': 'test@example.com',
  'displayName': 'Người dùng',
  'role': 'USER',
  'status': 'ACTIVE',
  'createdAt': '2026-11-27T10:00:00Z',
};
Map<String, Object?> areaJson(int id) => {
  'id': id,
  'parentId': null,
  'code': 'area_$id',
  'name': 'Khu vực $id',
  'level': 'PROVINCE',
  'weatherLatitude': 20.8,
  'weatherLongitude': 106.6,
};
Map<String, Object?> weatherJson(int id) => {
  'areaId': id,
  'areaName': 'Khu vực $id',
  'source': 'Open-Meteo',
  'sourceUrl': 'https://open-meteo.com',
  'timeZone': 'Asia/Ho_Chi_Minh',
  'dataOrigin': 'MODEL',
  'validAt': '2026-11-27T10:00:00Z',
  'fetchedAt': '2026-11-27T10:01:00Z',
  'temperatureC': null,
  'weatherCode': null,
  'isDay': null,
};
Map<String, Object?> forecastJson(int id) => {
  'areaId': id,
  'source': 'Open-Meteo',
  'sourceUrl': 'https://open-meteo.com',
  'timeZone': 'Asia/Ho_Chi_Minh',
  'fetchedAt': '2026-11-27T10:01:00Z',
  'hourly': <Object>[],
  'daily': <Object>[],
};
const postJson = {
  'id': 23,
  'areaId': 1,
  'stationId': null,
  'author': {'id': 7, 'displayName': 'Người dùng'},
  'title': 'Ghi nhận',
  'content': 'Nội dung',
  'postType': 'FLOOD_REPORT',
  'moderationStatus': 'PENDING',
  'observedAt': '2026-11-27T10:00:00Z',
  'publishedAt': null,
  'moderationReason': null,
  'media': <Object>[],
};

http.Response jsonReply(String body, int code) => http.Response.bytes(
  utf8.encode(body),
  code,
  headers: {'content-type': 'application/json; charset=utf-8'},
);
