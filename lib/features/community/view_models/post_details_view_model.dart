import 'dart:async';
import '../../../core/network/api_exception.dart';
import '../../../core/state/view_model.dart';
import '../../areas/repositories/areas_repository.dart';
import '../models/community.dart';
import '../repositories/community_repository.dart';

class PostDetailsViewModel extends ViewModel {
  PostDetailsViewModel(this.id, this._repository, {AreasRepository? areas})
    : _areas = areas;
  final int id;
  final CommunityRepository _repository;
  final AreasRepository? _areas;
  CommunityPost? post;
  String? areaName;
  ApiException? areaError;
  bool areaLoading = false, _disposed = false;
  int _areaRevision = 0;
  Future<void> refresh() {
    post = null;
    areaName = null;
    areaError = null;
    ++_areaRevision;
    areaLoading = false;
    return load(
      () async {
        final result = await _repository.post(id);
        if (result.id != id || result.status != 'APPROVED') {
          throw const ApiException(
            ApiErrorKind.invalidResponse,
            'Chưa thể xác nhận bài viết công khai.',
          );
        }
        return result;
      },
      (result) {
        post = result;
        if (_areas != null) unawaited(loadArea());
      },
    );
  }

  Future<void> loadArea() async {
    if (_disposed || _areas == null || post == null) return;
    final areaId = post!.areaId, revision = ++_areaRevision;
    areaLoading = true;
    areaError = null;
    notifyListeners();
    try {
      final values = await _areas.list();
      if (_disposed || revision != _areaRevision || post?.areaId != areaId) {
        return;
      }
      final matches = values.where((area) => area.id == areaId);
      if (matches.isEmpty) {
        throw const ApiException(
          ApiErrorKind.notFound,
          'Chưa có tên khu vực trong danh mục.',
        );
      }
      areaName = matches.first.name;
    } catch (e) {
      if (!_disposed && revision == _areaRevision) {
        areaError = e is ApiException
            ? e
            : const ApiException(
                ApiErrorKind.invalidResponse,
                'Chưa đọc được tên khu vực.',
              );
      }
    } finally {
      if (!_disposed && revision == _areaRevision) {
        areaLoading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    ++_areaRevision;
    super.dispose();
  }
}
