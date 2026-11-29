import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flood_ai/core/config/app_config.dart';
import 'package:flood_ai/core/network/api_client.dart';
import 'package:flood_ai/core/network/api_exception.dart';

void main() {
  test('config appends prefix once and encodes query', () {
    final config = AppConfig('http://localhost:5289/');
    final uri = config.uri('areas', {'search': 'Hải Phòng', 'empty': null});
    expect(uri.path, '/api/v1/areas');
    expect(uri.queryParameters, {'search': 'Hải Phòng'});
    expect(
      () => AppConfig('http://localhost:5289/api/v1'),
      throwsArgumentError,
    );
    expect(() => AppConfig('file:///tmp'), throwsArgumentError);
  });
  test(
    'Bearer is attached only to authenticated requests and 204 is handled',
    () async {
      final headers = <String?>[];
      final api = ApiClient(
        AppConfig('http://localhost:5289'),
        transport: MockClient((r) async {
          headers.add(r.headers['Authorization']);
          return http.Response('', 204);
        }),
      )..token = 'example';
      await api.request('GET', 'areas');
      await api.request('POST', 'auth/logout', authenticated: true);
      expect(headers, [null, 'Bearer example']);
      api.close();
    },
  );
  test('401 clears private session; 403 preserves it', () async {
    var code = 403, cleared = 0;
    final api =
        ApiClient(
            AppConfig('http://localhost:5289'),
            transport: MockClient((r) async => http.Response('{}', code)),
          )
          ..token = 'example'
          ..onUnauthorized = () async {
            cleared++;
          };
    await expectLater(
      api.request('GET', 'me', authenticated: true),
      throwsA(
        isA<ApiException>().having(
          (e) => e.kind,
          'kind',
          ApiErrorKind.forbidden,
        ),
      ),
    );
    expect(cleared, 0);
    code = 401;
    await expectLater(
      api.request('GET', 'me', authenticated: true),
      throwsA(isA<ApiException>()),
    );
    expect(cleared, 1);
    api.close();
  });
  test('late 401 from an older token cannot clear a new session', () async {
    final response = Completer<http.Response>();
    var cleared = false;
    final api =
        ApiClient(
            AppConfig('http://localhost:5289'),
            transport: MockClient((_) => response.future),
          )
          ..token = 'old'
          ..onUnauthorized = () async {
            cleared = true;
          };
    final request = api.request('GET', 'me', authenticated: true);
    api.token = 'new';
    response.complete(http.Response('{}', 401));
    await expectLater(request, throwsA(isA<ApiException>()));
    expect(cleared, false);
    api.close();
  });
  test(
    'field validation, missing session and network errors are typed',
    () async {
      final api = ApiClient(
        AppConfig('http://localhost:5289'),
        transport: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'errors': {
                'Title': ['Required'],
              },
            }),
            400,
          ),
        ),
      );
      await expectLater(
        api.request('POST', 'posts', authenticated: true),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.unauthorized,
          ),
        ),
      );
      await expectLater(
        api.request('POST', 'auth/register'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.fieldErrors['Title'],
            'field errors',
            ['Required'],
          ),
        ),
      );
      api.close();
      final offline = ApiClient(
        AppConfig('http://localhost:5289'),
        transport: MockClient(
          (_) async => throw http.ClientException('offline'),
        ),
      );
      await expectLater(
        offline.health(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.network,
          ),
        ),
      );
      offline.close();
    },
  );
  test(
    'invalid success JSON is not treated as an empty successful response',
    () async {
      final api = ApiClient(
        AppConfig('http://localhost:5289'),
        transport: MockClient((_) async => http.Response('<html>', 200)),
      );
      await expectLater(
        api.request('GET', 'areas'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.invalidResponse,
          ),
        ),
      );
      api.close();
    },
  );
  test(
    'image download sends authorization and preserves binary data',
    () async {
      final api = ApiClient(
        AppConfig('http://localhost:5289'),
        transport: MockClient((r) async {
          expect(r.headers['Authorization'], 'Bearer example');
          expect(r.url.path, '/api/v1/posts/1/media/2');
          return http.Response.bytes([137, 80, 78, 71], 200);
        }),
      )..token = 'example';
      expect(await api.image(1, 2), Uint8List.fromList([137, 80, 78, 71]));
      api.close();
    },
  );
}
