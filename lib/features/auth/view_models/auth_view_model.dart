import '../../../core/network/api_exception.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/state/view_model.dart';
import '../repositories/auth_repository.dart';

class AuthViewModel extends ViewModel {
  AuthViewModel(this._repository, this.session);
  final AuthRepository _repository;
  final SessionController session;
  String? message;

  void clearFeedback() {
    if (busy || (error == null && message == null)) return;
    error = null;
    message = null;
    notifyListeners();
  }

  Future<void> login(String email, String password) {
    if (busy) return Future.value();
    message = null;
    return load(() async {
      await session.login(email.trim(), password);
      if (session.user == null) {
        throw const ApiException(
          ApiErrorKind.unauthorized,
          'Phiên đăng nhập đã hết hạn.',
        );
      }
    }, (_) {});
  }

  Future<void> register(String email, String password, String name) {
    if (busy) return Future.value();
    message = null;
    return load(
      () => _repository.register(email.trim(), password, name.trim()),
      (_) => message = 'Đăng ký thành công. Bạn có thể đăng nhập.',
    );
  }
}
