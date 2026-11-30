import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/data_state.dart';
import '../repositories/community_repository.dart';
import '../view_models/my_comments_view_model.dart';
import 'widgets/comment_tile.dart';

class MyCommentsView extends StatefulWidget {
  const MyCommentsView({
    super.key,
    required this.repository,
    required this.ownerId,
    required this.postId,
  });
  final CommunityRepository repository;
  final int ownerId, postId;
  @override
  State<MyCommentsView> createState() => _MyCommentsViewState();
}

class _MyCommentsViewState extends State<MyCommentsView> {
  late final model = MyCommentsViewModel(widget.repository, widget.ownerId)
    ..refresh();
  @override
  void dispose() {
    model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) => Scaffold(
      appBar: AppBar(title: const Text('Bình luận của tôi')),
      body: AppContentWidth(
        child: RefreshIndicator(
          onRefresh: model.refresh,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              16,
              16,
              16,
              32,
            ).withBottomInsetOf(context),
            itemCount: model.comments.length + 2,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (model.busy) const LinearProgressIndicator(),
                    if (model.error != null)
                      InlineNotice(
                        message: model.error!.message,
                        action: model.busy ? null : model.refresh,
                      ),
                    if (model.comments.isEmpty &&
                        !model.busy &&
                        model.error == null)
                      const DataState(
                        title: 'Bạn chưa có bình luận',
                        message:
                            'Các bình luận bạn đã gửi sẽ xuất hiện tại đây.',
                      ),
                  ],
                );
              }
              if (index == model.comments.length + 1) {
                return model.hasNextPage
                    ? OutlinedButton(
                        onPressed: model.busy ? null : model.next,
                        child: const Text('Tải thêm'),
                      )
                    : const SizedBox.shrink();
              }
              final comment = model.comments[index - 1];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppSurface(
                  key: ValueKey('my-comment-${comment.id}'),
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                        child: Text(
                          comment.postId == widget.postId
                              ? 'Bài viết đang xem'
                              : 'Bài viết khác',
                          style: AppTypography.label,
                        ),
                      ),
                      CommentTile(comment: comment, own: true),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
}
