import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/session/session_controller.dart';
import '../models/community.dart';
import '../repositories/community_repository.dart';
import 'report_view_model.dart';

class PostCommentsViewModel extends ChangeNotifier {
  PostCommentsViewModel(
    this.postId,
    this._repository,
    this.session, {
    required this.postAvailable,
  }) {
    session.addListener(_sessionChanged);
    _sessionChanged();
  }
  final int postId;
  final CommunityRepository _repository;
  final SessionController session;
  final bool Function() postAvailable;
  List<CommunityComment> comments = [];
  final Map<int, CommunityComment> _own = {};
  List<CommunityComment> get ownSubmissions => _own.values
      .where(
        (c) =>
            c.author.id == session.user?.id &&
            !comments.any((public) => public.id == c.id),
      )
      .toList(growable: false);
  bool loading = false,
      loadingMore = false,
      sending = false,
      uncertain = false,
      hasNextPage = false;
  int page = 0;
  ApiException? error, pageError, sendError, ownError;
  String? receipt;
  bool _disposed = false;
  int _revision = 0, _identity = 0, _generation = -1, _ownRevision = 0;
  int? _owner;
  void _sessionChanged() {
    final owner = session.restoring ? null : session.user?.id;
    if (owner == _owner && _generation == session.generation) return;
    _owner = owner;
    _generation = session.generation;
    ++_identity;
    _own.clear();
    sending = uncertain = false;
    sendError = ownError = null;
    receipt = null;
    notifyListeners();
  }

  bool _current(int identity) =>
      !_disposed &&
      identity == _identity &&
      _owner != null &&
      session.user?.id == _owner &&
      session.generation == _generation &&
      !session.restoring;
  static ApiException _failure(Object e) => e is ApiException
      ? e
      : const ApiException(
          ApiErrorKind.invalidResponse,
          'Dữ liệu bình luận chưa tương thích. Vui lòng thử lại.',
        );
  Future<void> refresh() async {
    await Future.wait([_fetch(1), refreshOwn()]);
  }

  Future<void> next() => loading || loadingMore || !hasNextPage
      ? Future.value()
      : _fetch(page + 1);
  Future<void> _fetch(int requested) async {
    if (_disposed) return;
    final revision = ++_revision;
    final append = requested > 1;
    loading = !append;
    loadingMore = append;
    error = pageError = null;
    notifyListeners();
    try {
      final result = await _repository.comments(postId, page: requested);
      if (_disposed || revision != _revision) return;
      if (result.page != requested ||
          result.items.any(
            (c) => c.postId != postId || c.status != 'APPROVED',
          )) {
        throw const ApiException(
          ApiErrorKind.invalidResponse,
          'Phản hồi chưa khớp bài viết hoặc trạng thái công khai.',
        );
      }
      final ids = <int>{};
      comments = (append ? [...comments, ...result.items] : result.items)
          .where((c) => ids.add(c.id))
          .toList(growable: false);
      page = result.page;
      hasNextPage = result.hasNextPage;
    } catch (e) {
      if (_disposed || revision != _revision) return;
      final failure = _failure(e);
      if (failure.statusCode == 404) {
        comments = [];
        page = 0;
        hasNextPage = false;
      }
      if (append) {
        pageError = failure;
      } else {
        error = failure;
      }
    } finally {
      if (!_disposed && revision == _revision) {
        loading = loadingMore = false;
        notifyListeners();
      }
    }
  }

  Future<void> refreshOwn() async {
    final identity = _identity, revision = ++_ownRevision;
    if (!_current(identity) || _own.isEmpty) return;
    ownError = null;
    // Only revalidate receipts from this route, never enumerate others' drafts.
    for (final id in _own.keys.toList()) {
      if (!_current(identity) || revision != _ownRevision) return;
      try {
        final result = await _repository.myComment(id);
        if (!_current(identity) || revision != _ownRevision) return;
        if (result.id != id ||
            result.postId != postId ||
            result.author.id != _owner) {
          throw const ApiException(
            ApiErrorKind.invalidResponse,
            'Phản hồi bình luận cá nhân không khớp.',
          );
        }
        _own[id] = result;
      } catch (e) {
        if (!_current(identity) || revision != _ownRevision) return;
        final failure = _failure(e);
        if (failure.statusCode == 404) {
          _own.remove(id);
        } else {
          ownError = failure;
        }
      }
    }
    if (_current(identity) && revision == _ownRevision) notifyListeners();
  }

  Future<CommunityComment?> submit(String content) async {
    if (_disposed || sending || uncertain) return null;
    final identity = _identity;
    if (!_current(identity) || !postAvailable()) {
      sendError = const ApiException(
        ApiErrorKind.unauthorized,
        'Đăng nhập và tải lại bài viết trước khi gửi bình luận.',
      );
      notifyListeners();
      return null;
    }
    final text = content.trim();
    if (text.isEmpty || text.length > 2000) {
      sendError = const ApiException(
        ApiErrorKind.validation,
        'Nhập bình luận từ 1 đến 2000 ký tự.',
      );
      notifyListeners();
      return null;
    }
    sending = true;
    sendError = null;
    receipt = null;
    notifyListeners();
    try {
      final result = await _repository.comment(postId, text);
      if (!_current(identity)) return null;
      if (result.postId != postId ||
          result.author.id != _owner ||
          result.id <= 0) {
        throw const ApiException(
          ApiErrorKind.invalidResponse,
          'Phản hồi gửi bình luận không khớp.',
        );
      }
      _own[result.id] = result;
      receipt = switch (result.status) {
        'APPROVED' => 'Đã gửi bình luận. Bình luận đã được công khai.',
        'PENDING' => 'Đã gửi bình luận để duyệt.',
        _ => 'Đã nhận phản hồi. Kiểm tra trạng thái bình luận của bạn.',
      };
      unawaited(_fetch(1));
      return result;
    } catch (e) {
      if (_current(identity)) {
        sendError = _failure(e);
        uncertain = writeMayHaveSucceeded(e);
      }
      return null;
    } finally {
      if (_current(identity)) {
        sending = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    ++_revision;
    session.removeListener(_sessionChanged);
    super.dispose();
  }
}
