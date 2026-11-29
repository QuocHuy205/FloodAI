import '../../../core/session/session_controller.dart';
import '../../../core/state/view_model.dart';

class ProfileViewModel extends ViewModel {
  ProfileViewModel(this.session);
  final SessionController session;
  Future<void> updateName(String value) =>
      load(() => session.updateName(value.trim()), (_) {});
  Future<void> logout() => load(session.logout, (_) {});
}
