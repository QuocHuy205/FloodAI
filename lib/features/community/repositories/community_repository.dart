import 'dart:typed_data';
import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../models/community.dart';

class CommunityRepository {
  CommunityRepository(this._api);
  final ApiClient _api;
  Future<ApiPage<CommunityPost>> feed(
    int areaId, {
    int page = 1,
    int pageSize = 20,
    PostType? type,
    DateTime? from,
    DateTime? to,
  }) async => ApiPage.fromJson(
    object(
      await _api.request(
        'GET',
        'areas/$areaId/posts',
        query: {
          'page': page,
          'pageSize': pageSize,
          'type': type?.value,
          'from': from?.toUtc().toIso8601String(),
          'to': to?.toUtc().toIso8601String(),
        },
      ),
    ),
    CommunityPost.fromJson,
  );
  Future<ApiPage<CommunityPost>> followedFeed({int page = 1}) async =>
      ApiPage.fromJson(
        object(
          await _api.request(
            'GET',
            'me/followed-areas/posts',
            authenticated: true,
            query: {'page': page},
          ),
        ),
        CommunityPost.fromJson,
      );
  Future<CommunityPost> post(int id, {bool own = false}) async =>
      CommunityPost.fromJson(
        object(
          await _api.request(
            'GET',
            own ? 'me/posts/$id' : 'posts/$id',
            authenticated: own,
          ),
        ),
      );
  Future<ApiPage<CommunityPost>> mine({int page = 1}) async => ApiPage.fromJson(
    object(
      await _api.request(
        'GET',
        'me/posts',
        authenticated: true,
        query: {'page': page},
      ),
    ),
    CommunityPost.fromJson,
  );
  Future<CommunityPost> create(PostInput input) async => CommunityPost.fromJson(
    object(
      await _api.request(
        'POST',
        'posts',
        authenticated: true,
        body: input.toJson(),
      ),
    ),
  );
  Future<CommunityPost> update(int id, PostInput input) async =>
      CommunityPost.fromJson(
        object(
          await _api.request(
            'PATCH',
            'posts/$id',
            authenticated: true,
            body: input.toJson(),
          ),
        ),
      );
  Future<void> delete(int id) =>
      _api.request('DELETE', 'posts/$id', authenticated: true);
  Future<ApiPage<CommunityComment>> comments(
    int postId, {
    int page = 1,
  }) async => ApiPage.fromJson(
    object(
      await _api.request(
        'GET',
        'posts/$postId/comments',
        query: {'page': page},
      ),
    ),
    CommunityComment.fromJson,
  );
  Future<ApiPage<CommunityComment>> myComments({int page = 1}) async =>
      ApiPage.fromJson(
        object(
          await _api.request(
            'GET',
            'me/comments',
            authenticated: true,
            query: {'page': page},
          ),
        ),
        CommunityComment.fromJson,
      );
  Future<CommunityComment> myComment(int id) async => CommunityComment.fromJson(
    object(await _api.request('GET', 'me/comments/$id', authenticated: true)),
  );
  Future<CommunityComment> comment(int postId, String content) async =>
      CommunityComment.fromJson(
        object(
          await _api.request(
            'POST',
            'posts/$postId/comments',
            authenticated: true,
            body: {'content': content},
          ),
        ),
      );
  Future<void> editComment(int id, String content) => _api.request(
    'PATCH',
    'comments/$id',
    authenticated: true,
    body: {'content': content},
  );
  Future<void> deleteComment(int id) =>
      _api.request('DELETE', 'comments/$id', authenticated: true);
  Future<void> report({int? postId, int? commentId, required String reason}) {
    if ((postId == null) == (commentId == null)) {
      throw ArgumentError('Chọn đúng một bài hoặc bình luận.');
    }
    return _api.request(
      'POST',
      'content-reports',
      authenticated: true,
      body: {'postId': postId, 'commentId': commentId, 'reason': reason},
    );
  }

  Future<PostMedia> upload(int postId, UploadImage image) async =>
      PostMedia.fromJson(
        await _api.uploadImage(postId, image.bytes, image.name),
      );
  Future<Uint8List> image(int postId, int mediaId) =>
      _api.image(postId, mediaId);
  Future<void> deleteImage(int postId, int mediaId) => _api.request(
    'DELETE',
    'posts/$postId/media/$mediaId',
    authenticated: true,
  );
}
