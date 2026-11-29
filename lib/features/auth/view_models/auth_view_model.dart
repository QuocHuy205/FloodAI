import '../../../core/session/session_controller.dart';
import '../../../core/state/view_model.dart';
import '../repositories/auth_repository.dart';

class AuthViewModel extends ViewModel {
  AuthViewModel(this._repository, this.session);
  final AuthRepository _repository;
  final SessionController session;
  String? message;
  Future<void> login(String email, String password) {
    if (busy) return Future.value();
    message = null;
    return load(() => session.login(email.trim(), password), (_) {});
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
