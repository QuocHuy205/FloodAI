import '../../../core/state/view_model.dart';
import '../../../core/network/api_exception.dart';
import '../models/community.dart';
import '../repositories/community_repository.dart';

class MyCommentsViewModel extends ViewModel {
  MyCommentsViewModel(this._repository, this.ownerId);
  final CommunityRepository _repository;
  final int ownerId;
  List<CommunityComment> comments = [];
  int page = 0;
  bool hasNextPage = false;
  Future<void> refresh() => _page(1);
  Future<void> next() =>
      busy || !hasNextPage ? Future.value() : _page(page + 1);
  Future<void> _page(int requested) =>
      load(() => _repository.myComments(page: requested), (result) {
        if (result.page != requested ||
            result.items.any((c) => c.author.id != ownerId)) {
          throw const ApiException(
            ApiErrorKind.invalidResponse,
            'Phản hồi bình luận cá nhân không khớp tài khoản.',
          );
        }
        final ids = <int>{};
        comments =
            (requested == 1 ? result.items : [...comments, ...result.items])
                .where((c) => ids.add(c.id))
                .toList(growable: false);
        page = result.page;
        hasNextPage = result.hasNextPage;
      });
}
