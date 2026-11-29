import 'dart:typed_data';
import '../../../core/network/json.dart';

enum PostType {
  floodReport('FLOOD_REPORT', 'Ghi nhận ngập'),
  weatherUpdate('WEATHER_UPDATE', 'Cập nhật thời tiết'),
  discussion('DISCUSSION', 'Thảo luận'),
  other('OTHER', 'Khác');

  const PostType(this.value, this.label);
  final String value, label;
}

class Author {
  Author.fromJson(Json j)
    : id = j.integer('id'),
      displayName = j.text('displayName');
  final int id;
  final String displayName;
}

class PostMedia {
  PostMedia.fromJson(Json j)
    : id = j.integer('id'),
      mediaType = j.text('mediaType'),
      sortOrder = j.integer('sortOrder');
  final int id, sortOrder;
  final String mediaType;
}

class CommunityPost {
  CommunityPost.fromJson(Json j)
    : id = j.integer('id'),
      areaId = j.integer('areaId'),
      stationId = j.optionalInt('stationId'),
      author = Author.fromJson(object(j['author'])),
      title = j.text('title'),
      content = j.text('content'),
      type = j.text('postType'),
      status = j.text('moderationStatus'),
      observedAt = j.instant('observedAt'),
      publishedAt = j.optionalText('publishedAt') == null
          ? null
          : j.instant('publishedAt'),
      moderationReason = j.optionalText('moderationReason'),
      media = objects(j['media'], PostMedia.fromJson);
  final int id, areaId;
  final int? stationId;
  final Author author;
  final String title, content, type, status;
  final DateTime observedAt;
  final DateTime? publishedAt;
  final String? moderationReason;
  final List<PostMedia> media;
}

class CommunityComment {
  CommunityComment.fromJson(Json j)
    : id = j.integer('id'),
      postId = j.integer('postId'),
      author = Author.fromJson(object(j['author'])),
      content = j.text('content'),
      status = j.text('moderationStatus'),
      createdAt = j.instant('createdAt'),
      publishedAt = j.optionalText('publishedAt') == null
          ? null
          : j.instant('publishedAt'),
      moderationReason = j.optionalText('moderationReason');
  final int id, postId;
  final Author author;
  final String content, status;
  final DateTime createdAt;
  final DateTime? publishedAt;
  final String? moderationReason;
}

class PostInput {
  const PostInput({
    required this.areaId,
    required this.title,
    required this.content,
    required this.type,
    required this.observedAt,
    this.stationId,
  });
  final int areaId;
  final int? stationId;
  final String title, content;
  final PostType type;
  final DateTime observedAt;
  Json toJson() => {
    'areaId': areaId,
    'stationId': stationId,
    'title': title,
    'content': content,
    'postType': type.value,
    'observedAt': observedAt.toUtc().toIso8601String(),
  };
}

class UploadImage {
  const UploadImage(this.name, this.bytes);
  final String name;
  final Uint8List bytes;
}
