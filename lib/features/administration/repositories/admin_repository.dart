import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../models/moderation.dart';

class AdminRepository {
  AdminRepository(this._api);
  final ApiClient _api;
  Future<ApiPage<ModerationItem>> queue({
    bool comments = false,
    int page = 1,
  }) async => ApiPage.fromJson(
    object(
      await _api.request(
        'GET',
        'admin/moderation/queue',
        authenticated: true,
        query: {'kind': comments ? 'comment' : 'post', 'page': page},
      ),
    ),
    ModerationItem.fromJson,
  );
  Future<void> decide(
    int id,
    ModerationDecision decision, {
    bool comment = false,
    String? reason,
  }) {
    if (decision != ModerationDecision.approve &&
        (reason == null || reason.trim().isEmpty)) {
      throw ArgumentError('Cần lý do để từ chối hoặc ẩn nội dung.');
    }
    return _api.request(
      'POST',
      'admin/${comment ? 'comments' : 'posts'}/$id/${decision.name}',
      authenticated: true,
      body: {'reason': reason},
    );
  }

  Future<ApiPage<ContentReport>> reports({
    int page = 1,
    int? postId,
    int? commentId,
  }) async => ApiPage.fromJson(
    object(
      await _api.request(
        'GET',
        'admin/content-reports',
        authenticated: true,
        query: {'page': page, 'postId': postId, 'commentId': commentId},
      ),
    ),
    ContentReport.fromJson,
  );
  Future<void> resolve(
    int id,
    ReportResolution resolution, {
    required String reason,
  }) {
    if (reason.trim().isEmpty) throw ArgumentError('Cần lý do xử lý báo cáo.');
    return _api.request(
      'POST',
      'admin/content-reports/$id/resolve',
      authenticated: true,
      body: {
        'resolution': resolution.name.toUpperCase(),
        'reason': reason.trim(),
      },
    );
  }

  Future<ApiPage<ModerationHistory>> history({
    int page = 1,
    int? postId,
    int? commentId,
  }) async => ApiPage.fromJson(
    object(
      await _api.request(
        'GET',
        'admin/moderation/history',
        authenticated: true,
        query: {'page': page, 'postId': postId, 'commentId': commentId},
      ),
    ),
    ModerationHistory.fromJson,
  );
  Future<void> setUserLocked(int id, bool locked) => _api.request(
    'PATCH',
    'admin/users/$id/status',
    authenticated: true,
    body: {'locked': locked},
  );
}
