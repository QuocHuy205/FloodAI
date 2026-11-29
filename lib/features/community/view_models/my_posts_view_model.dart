import '../../../core/state/view_model.dart';
import '../models/community.dart';
import '../repositories/community_repository.dart';

class MyPostsViewModel extends ViewModel {
  MyPostsViewModel(this._repository);
  final CommunityRepository _repository;
  List<CommunityPost> posts = [];
  int page = 0;
  bool hasNextPage = false;
  Future<void> refresh() => _page(1);
  Future<void> next() =>
      busy || !hasNextPage ? Future.value() : _page(page + 1);
  Future<void> _page(int requested) =>
      load(() => _repository.mine(page: requested), (result) {
        posts = requested == 1 ? result.items : [...posts, ...result.items];
        page = result.page;
        hasNextPage = result.hasNextPage;
      });
}
