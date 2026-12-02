import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../config/app_config.dart';
import 'api_exception.dart';
import 'json.dart';

class ApiClient {
  ApiClient(this.config, {http.Client? transport})
    : _transport = transport ?? http.Client();
  final AppConfig config;
  final http.Client _transport;
  String? token;

  Future<void> Function()? onUnauthorized;

  Future<Object?> request(
    String method,
    String path, {
    Json? body,
    Map<String, Object?> query = const {},
    bool authenticated = false,
  }) async {
    if (authenticated && token == null) {
      throw const ApiException(
        ApiErrorKind.unauthorized,
        'Vui lòng đăng nhập để tiếp tục.',
      );
    }
    final request = http.Request(method, config.uri(path, query));
    request.headers['Accept'] = 'application/json';
    // Public calls intentionally do not carry a session token.
    if (authenticated) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    return _decode(
      await _send(request),
      authenticated,
      request.headers['Authorization'],
    );
  }

  Future<http.Response> _send(http.BaseRequest request) async {
    try {
      return await (() async => http.Response.fromStream(
        await _transport.send(request),
      ))().timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw const ApiException(
        ApiErrorKind.timeout,
        'Kết nối quá thời gian chờ. Vui lòng thử lại.',
      );
    } on http.ClientException {
      throw const ApiException(
        ApiErrorKind.network,
        kIsWeb
            ? 'Trình duyệt không kết nối được API. Hãy thử lại. Nếu lỗi tiếp diễn, kiểm tra HTTPS và quyền truy cập từ địa chỉ Web này (CORS).'
            : 'Không kết nối được backend. Kiểm tra mạng và địa chỉ API.',
      );
    }
  }

  Future<Object?> _decode(
    http.Response response,
    bool authenticated,
    String? sentAuthorization,
  ) async {
    Object? payload;
    if (response.bodyBytes.isNotEmpty) {
      try {
        payload = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          throw const ApiException(
            ApiErrorKind.invalidResponse,
            'Phản hồi backend không đúng định dạng JSON.',
          );
        }
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode == 401 &&
          authenticated &&
          sentAuthorization == 'Bearer $token') {
        await onUnauthorized?.call();
      }
      throw ApiException.http(response.statusCode, payload);
    }
    return payload;
  }

  Future<bool> health() async {
    final response = await _send(
      http.Request('GET', config.baseUri.replace(path: '/health')),
    );
    if (response.statusCode != 200) {
      throw ApiException.http(response.statusCode, null);
    }
    return response.body.trim() == 'Healthy';
  }

  Future<Json> uploadImage(int postId, Uint8List bytes, String filename) async {
    if (token == null) {
      throw const ApiException(
        ApiErrorKind.unauthorized,
        'Vui lòng đăng nhập.',
      );
    }
    if (bytes.length > 5 * 1024 * 1024) {
      throw const ApiException(
        ApiErrorKind.validation,
        'Ảnh không được vượt quá 5 MiB.',
      );
    }
    final extension = filename.split('.').last.toLowerCase();
    final subtype = switch (extension) {
      'jpg' || 'jpeg' => 'jpeg',
      'png' => 'png',
      'webp' => 'webp',
      _ => null,
    };
    if (subtype == null) {
      throw const ApiException(
        ApiErrorKind.validation,
        'Chỉ hỗ trợ ảnh JPEG, PNG hoặc WebP.',
      );
    }
    final request = http.MultipartRequest(
      'POST',
      config.uri('posts/$postId/media'),
    );
    request.headers['Authorization'] = 'Bearer $token';
    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: filename,
        contentType: MediaType('image', subtype),
      ),
    );
    return object(
      await _decode(
        await _send(request),
        true,
        request.headers['Authorization'],
      ),
    );
  }

  Future<Uint8List> image(int postId, int mediaId) async {
    final request = http.Request(
      'GET',
      config.uri('posts/$postId/media/$mediaId'),
    );
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    final response = await _send(request);
    if (response.statusCode != 200) {
      await _decode(response, token != null, request.headers['Authorization']);
    }
    return response.bodyBytes;
  }

  void close() => _transport.close();
}
