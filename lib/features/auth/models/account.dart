import '../../../core/network/json.dart';

class Account {
  Account.fromJson(Json json)
    : id = json.integer('id'),
      email = json.text('email'),
      displayName = json.text('displayName'),
      role = json.text('role'),
      status = json.text('status'),
      createdAt = json.instant('createdAt');
  final int id;
  final String email, displayName, role, status;
  final DateTime createdAt;
  bool get isAdmin => role == 'ADMIN';
}

class LoginSession {
  LoginSession.fromJson(Json json)
    : accessToken = json.text('accessToken'),
      expiresAt = json.instant('expiresAt'),
      user = Account.fromJson(object(json['user']));
  final String accessToken;
  final DateTime expiresAt;
  final Account user;
}
