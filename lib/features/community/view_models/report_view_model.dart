import '../../../core/network/api_exception.dart';
import '../../../core/state/view_model.dart';
import '../repositories/community_repository.dart';

bool writeMayHaveSucceeded(Object e) =>
    e is! ApiException ||
    e.kind == ApiErrorKind.network ||
    e.kind == ApiErrorKind.timeout ||
    e.kind == ApiErrorKind.invalidResponse ||
    (e.statusCode != null && e.statusCode! >= 500);

class ReportViewModel extends ViewModel {
  ReportViewModel(
    this.postId,
    this._repository,
    this._ownerIsCurrent, {
    this.commentId,
  }) : assert((postId == null) != (commentId == null));
  final int? postId, commentId;
  final CommunityRepository _repository;
  final bool Function() _ownerIsCurrent;
  bool sent = false, uncertain = false;
  Future<void> submit(String reason) async {
    if (busy || sent || uncertain) return;
    await load(() async {
      if (!_ownerIsCurrent()) {
        throw const ApiException(
          ApiErrorKind.unauthorized,
          'Vui lòng đăng nhập lại trước khi gửi báo cáo.',
        );
      }
      try {
        await _repository.report(
          postId: postId,
          commentId: commentId,
          reason: reason.trim(),
        );
      } catch (e) {
        uncertain = writeMayHaveSucceeded(e);
        rethrow;
      }
      return _ownerIsCurrent();
    }, (current) => sent = current);
  }
}
