import '../../../core/network/json.dart';
import '../../community/models/community.dart';

enum ModerationDecision { approve, reject, hide }

enum ReportResolution { resolved, dismissed }

class ModerationItem {
  ModerationItem.fromJson(Json j)
    : id = j.integer('id'),
      kind = j.text('kind'),
      parentPostId = j.optionalInt('parentPostId'),
      areaId = j.integer('areaId'),
      title = j.optionalText('title'),
      content = j.text('content'),
      author = Author.fromJson(object(j['author'])),
      media = objects(j['media'], PostMedia.fromJson);
  final int id, areaId;
  final int? parentPostId;
  final String kind, content;
  final String? title;
  final Author author;
  final List<PostMedia> media;
}

class ModerationHistory {
  ModerationHistory.fromJson(Json j)
    : id = j.integer('id'),
      adminId = j.integer('adminId'),
      postId = j.optionalInt('postId'),
      commentId = j.optionalInt('commentId'),
      action = j.text('action'),
      reason = j.optionalText('reason'),
      createdAt = j.instant('createdAt');
  final int id, adminId;
  final int? postId, commentId;
  final String action;
  final String? reason;
  final DateTime createdAt;
}

class ContentReport {
  ContentReport.fromJson(Json j)
    : id = j.integer('id'),
      reporterId = j.integer('reporterId'),
      postId = j.optionalInt('postId'),
      commentId = j.optionalInt('commentId'),
      parentPostId = j.integer('parentPostId'),
      content = j.text('content'),
      status = j.text('contentStatus'),
      deleted = j.boolean('contentDeleted'),
      reason = j.text('reason'),
      pendingReporterCount = j.integer('pendingReporterCount');
  final int id, reporterId, parentPostId, pendingReporterCount;
  final int? postId, commentId;
  final String content, status, reason;
  final bool deleted;
}
