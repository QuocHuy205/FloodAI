import 'package:flutter/foundation.dart';
import '../../../core/network/api_exception.dart';
import '../models/community.dart';
import '../../areas/models/area.dart';
import '../repositories/community_repository.dart';

class CommunityViewModel extends ChangeNotifier {
  CommunityViewModel(this._repository);
  final CommunityRepository _repository;
  List<CommunityPost> posts = [];

  // Only the public Web feed uses this short-lived window. Reuse both the
  // outstanding request and the Uint8List key used by Flutter's image cache.
  final _previews = <(int, int), Future<Uint8List>>{};

  Future<Uint8List> preview(int postId, int mediaId) async {
    final key = (postId, mediaId);
    final request = _previews.remove(key) ?? _repository.image(postId, mediaId);
    _previews[key] = request;
    if (_previews.length > 6) _previews.remove(_previews.keys.first);
    try {
      final bytes = await request;
      if (bytes.lengthInBytes > 2 * 1024 * 1024 &&
          identical(_previews[key], request)) {
        _previews.remove(key);
      }
      return bytes;
    } catch (_) {
      if (identical(_previews[key], request)) _previews.remove(key);
      rethrow;
    }
  }

  int? areaId;
  Area? selectedArea;
  String? areaName;
  PostType? type;
  int page = 0;
  bool hasNextPage = false, busy = false, loadingMore = false;
  ApiException? error, pageError;
  int _revision = 0;
  bool _disposed = false;

  Future<void> select(
    int id, {
    String? name,
    Area? area,
    PostType? initialType,
  }) {
    if (_disposed) return Future.value();
    selectedArea = area;
    areaId = id;
    areaName = name;
    type = initialType;
    return _first(clear: true);
  }

  Future<void> filter(PostType? next) {
    if (_disposed || type == next) return Future.value();
    type = next;
    if (areaId == null) {
      notifyListeners();
      return Future.value();
    }
    return _first(clear: true);
  }

  Future<void> refresh() => _first(clear: false);
  Future<void> _first({required bool clear}) {
    if (_disposed || areaId == null) return Future.value();
    _previews.clear();
    if (clear) {
      posts = [];
      page = 0;
      hasNextPage = false;
    }
    return _fetch(1);
  }

  Future<void> next() =>
      busy || loadingMore || !hasNextPage ? Future.value() : _fetch(page + 1);

  Future<void> _fetch(int requestedPage) async {
    if (_disposed || areaId == null) return;
    final revision = ++_revision, id = areaId!, requestedType = type;
    final append = requestedPage > 1;
    busy = !append;
    loadingMore = append;
    error = null;
    pageError = null;
    notifyListeners();
    try {
      final result = await _repository.feed(
        id,
        page: requestedPage,
        type: requestedType,
      );
      if (_disposed || revision != _revision) return;
      if (result.page != requestedPage ||
          result.items.any(
            (post) =>
                post.status != 'APPROVED' ||
                (requestedType != null && post.type != requestedType.value),
          )) {
        throw const ApiException(
          ApiErrorKind.invalidResponse,
          'Bảng tin chưa khớp bộ lọc hoặc trạng thái công khai. Vui lòng thử lại.',
        );
      }
      final combined = append ? [...posts, ...result.items] : result.items;
      final ids = <int>{};
      posts = combined
          .where((post) => ids.add(post.id))
          .toList(growable: false);
      page = result.page;
      hasNextPage = result.hasNextPage;
    } catch (e) {
      if (_disposed || revision != _revision) return;
      final failure = e is ApiException
          ? e
          : const ApiException(
              ApiErrorKind.invalidResponse,
              'Dữ liệu bảng tin chưa tương thích.',
            );
      if (append) {
        pageError = failure;
      } else {
        error = failure;
      }
    } finally {
      if (!_disposed && revision == _revision) {
        busy = loadingMore = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _previews.clear();
    _disposed = true;
    ++_revision;
    super.dispose();
  }
}
