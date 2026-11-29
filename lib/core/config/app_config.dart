import 'package:flutter/foundation.dart';

class AppConfig {
  AppConfig(String value) : baseUri = Uri.parse(value) {
    if (!baseUri.hasAuthority ||
        !['http', 'https'].contains(baseUri.scheme) ||
        baseUri.path != '' && baseUri.path != '/' ||
        baseUri.hasQuery ||
        baseUri.hasFragment) {
      throw ArgumentError(
        'API_BASE_URL phải là origin HTTP(S), không gồm /api/v1.',
      );
    }
    if (kReleaseMode && baseUri.scheme != 'https') {
      throw ArgumentError('Bản release yêu cầu API HTTPS.');
    }
  }

  factory AppConfig.fromEnvironment() {
    const configured = String.fromEnvironment('API_BASE_URL');
    if (configured.isNotEmpty) return AppConfig(configured);
    if (kReleaseMode) {
      throw ArgumentError('Cần cấu hình API_BASE_URL khi build release.');
    }
    return AppConfig(
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? 'http://10.0.2.2:5289'
          : 'http://localhost:5289',
    );
  }

  final Uri baseUri;

  Uri uri(String path, [Map<String, Object?> query = const {}]) =>
      baseUri.replace(
        path: '/api/v1/$path',
        queryParameters: {
          for (final e in query.entries)
            if (e.value != null) e.key: '${e.value}',
        },
      );
}
