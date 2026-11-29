import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:flood_ai/core/config/app_config.dart';
import 'package:flood_ai/core/network/api_client.dart';
import 'package:flood_ai/core/network/api_exception.dart';
import 'package:flood_ai/core/session/session_controller.dart';
import 'package:flood_ai/features/auth/repositories/auth_repository.dart';
import 'support/fixtures.dart';

void main() {
  test(
    'login persists token; logout clears locally even when backend fails',
    () async {
      final api = ApiClient(
        AppConfig('http://localhost:5289'),
        transport: MockClient(
          (r) async => r.url.path.endsWith('/login')
              ? jsonReply(
                  jsonEncode({
                    'accessToken': 'example',
                    'expiresAt': DateTime.now()
                        .toUtc()
                        .add(const Duration(hours: 8))
                        .toIso8601String(),
                    'user': accountJson,
                  }),
                  200,
                )
              : jsonReply('{}', 503),
        ),
      );
      final store = MemoryTokenStore();
      final session = SessionController(api, AuthRepository(api), store);
      await session.login('test@example.com', 'example-password');
      expect(store.value, 'example');
      expect(session.user!.id, 7);
      expect(session.user!.isAdmin, false);
      await expectLater(session.logout(), throwsA(isA<ApiException>()));
      expect(store.value, isNull);
      expect(api.token, isNull);
      expect(session.user, isNull);
      session.dispose();
      api.close();
    },
  );
  test(
    'restore validates stored token against backend and clears expired sessions',
    () async {
      final api = ApiClient(
        AppConfig('http://localhost:5289'),
        transport: MockClient((_) async => jsonReply('{}', 401)),
      );
      final store = MemoryTokenStore()..value = 'expired';
      final session = SessionController(api, AuthRepository(api), store);
      await session.restore();
      expect(store.value, isNull);
      expect(session.user, isNull);
      expect(session.restoring, false);
      expect(session.restoreError, isNull);
      session.dispose();
      api.close();
    },
  );
  test(
    'temporary restore outage preserves secure token and does not expose a user',
    () async {
      final api = ApiClient(
        AppConfig('http://localhost:5289'),
        transport: MockClient((_) async => jsonReply('{}', 503)),
      );
      final store = MemoryTokenStore()..value = 'valid';
      final session = SessionController(api, AuthRepository(api), store);
      await session.restore();
      expect(store.value, 'valid');
      expect(session.user, isNull);
      expect(api.token, isNull);
      expect(session.restoreError!.kind, ApiErrorKind.unavailable);
      session.dispose();
      api.close();
    },
  );
}
