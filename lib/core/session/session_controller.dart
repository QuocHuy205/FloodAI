import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../features/auth/models/account.dart';
import '../../features/auth/repositories/auth_repository.dart';
import '../network/api_client.dart';
import '../network/api_exception.dart';
import 'token_store.dart';

class SessionController extends ChangeNotifier {
  SessionController(this._api, this._auth, this._store) {
    _api.onUnauthorized = clear;
  }
  final ApiClient _api;
  final AuthRepository _auth;
  final TokenStore _store;
  Account? user;
  bool restoring = true;
  ApiException? restoreError;
  Timer? _expiry;
  int generation = 0;

  Future<void> restore() async {
    restoring = true;
    restoreError = null;
    notifyListeners();
    try {
      _api.token = await _store.read();
      if (_api.token != null) user = await _auth.profile();
    } on ApiException catch (e) {
      if (e.kind != ApiErrorKind.unauthorized) restoreError = e;
      _api.token = null;
      user = null;
    } catch (_) {
      restoreError = const ApiException(
        ApiErrorKind.unavailable,
        'Không đọc được kho lưu phiên an toàn.',
      );
      _api.token = null;
      user = null;
    } finally {
      restoring = false;
      notifyListeners();
    }
  }

  Future<void> login(String email, String password) async {
    final session = await _auth.login(email, password);
    await _store.write(session.accessToken);
    _api.token = session.accessToken;
    user = session.user;
    generation++;
    _expiry?.cancel();
    final remaining = session.expiresAt.difference(DateTime.now());
    if (remaining.isNegative) {
      await clear();
      return;
    }
    _expiry = Timer(remaining, () {
      unawaited(clear());
    });
    notifyListeners();
  }

  Future<void> clear() async {
    _expiry?.cancel();
    _api.token = null;
    user = null;
    generation++;
    notifyListeners();
    await _store.clear();
  }

  Future<void> logout() async {
    try {
      if (_api.token != null) await _auth.logout();
    } finally {
      await clear();
    }
  }

  Future<void> changePassword(String current, String next) async {
    await _auth.changePassword(current, next);
    await clear();
  }

  Future<void> updateName(String name) async {
    user = await _auth.updateProfile(name);
    notifyListeners();
  }

  @override
  void dispose() {
    _expiry?.cancel();
    _api.onUnauthorized = null;
    super.dispose();
  }
}
