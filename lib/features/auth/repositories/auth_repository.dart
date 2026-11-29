import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../models/account.dart';

class AuthRepository {
  AuthRepository(this._api);
  final ApiClient _api;
  Future<Account> register(String email, String password, String name) async =>
      Account.fromJson(
        object(
          await _api.request(
            'POST',
            'auth/register',
            body: {'email': email, 'password': password, 'displayName': name},
          ),
        ),
      );
  Future<LoginSession> login(String email, String password) async =>
      LoginSession.fromJson(
        object(
          await _api.request(
            'POST',
            'auth/login',
            body: {'email': email, 'password': password},
          ),
        ),
      );
  Future<void> logout() =>
      _api.request('POST', 'auth/logout', authenticated: true);
  Future<void> changePassword(String current, String next) => _api.request(
    'POST',
    'auth/change-password',
    authenticated: true,
    body: {'currentPassword': current, 'newPassword': next},
  );
  Future<void> forgotPassword(String email) =>
      _api.request('POST', 'auth/forgot-password', body: {'email': email});
  Future<void> resetPassword(String token, String password) => _api.request(
    'POST',
    'auth/reset-password',
    body: {'token': token, 'newPassword': password},
  );
  Future<Account> profile() async => Account.fromJson(
    object(await _api.request('GET', 'me', authenticated: true)),
  );
  Future<Account> updateProfile(String name) async => Account.fromJson(
    object(
      await _api.request(
        'PATCH',
        'me',
        authenticated: true,
        body: {'displayName': name},
      ),
    ),
  );
}
