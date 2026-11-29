import '../../../core/network/api_exception.dart';
import '../../../core/state/view_model.dart';
import '../models/community.dart';
import '../repositories/community_repository.dart';
import 'report_view_model.dart';

class PostComposerViewModel extends ViewModel {
  PostComposerViewModel(this._repository, {bool Function()? ownerIsCurrent})
    : _ownerIsCurrent = ownerIsCurrent;
  final CommunityRepository _repository;
  final bool Function()? _ownerIsCurrent;
  CommunityPost? createdPost;
  final List<UploadImage> pendingImages = [];
  bool uncertain = false, _disposed = false;
  bool get complete =>
      createdPost != null &&
      pendingImages.isEmpty &&
      error == null &&
      !uncertain;
  bool get _active => !_disposed && (_ownerIsCurrent?.call() ?? true);
  void _checkOwner() {
    if (!_active) {
      throw const ApiException(
        ApiErrorKind.unauthorized,
        'Phiên đã thay đổi. Vui lòng đăng nhập lại.',
      );
    }
  }

  Future<void> submit(PostInput input, List<UploadImage> images) async {
    if (busy || uncertain || complete || _disposed) return;
    await load(() async {
      _checkOwner();
      if (createdPost == null) {
        try {
          final post = await _repository.create(input);
          _checkOwner();
          createdPost = post;
          pendingImages.addAll(images);
        } catch (e) {
          if (_active) uncertain = writeMayHaveSucceeded(e);
          rethrow;
        }
      }
      while (pendingImages.isNotEmpty) {
        _checkOwner();
        try {
          await _repository.upload(createdPost!.id, pendingImages.first);
        } catch (e) {
          if (_active) uncertain = writeMayHaveSucceeded(e);
          rethrow;
        }
        _checkOwner();
        pendingImages.removeAt(0);
      }
      return true;
    }, (_) {});
  }

  void finishWithoutRemainingImages() {
    if (!_active || busy || uncertain || createdPost == null) return;
    pendingImages.clear();
    error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
