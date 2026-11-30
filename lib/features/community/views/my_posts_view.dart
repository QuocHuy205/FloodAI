import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/data_state.dart';
import '../repositories/community_repository.dart';
import '../presentation/community_status.dart';
import '../view_models/my_posts_view_model.dart';
import 'widgets/community_post_card.dart';
import 'widgets/post_photo.dart';

class MyPostsView extends StatefulWidget {
  const MyPostsView({super.key, required this.repository});
  final CommunityRepository repository;
  @override
  State<MyPostsView> createState() => _MyPostsViewState();
}

class _MyPostsViewState extends State<MyPostsView> {
  late final model = MyPostsViewModel(widget.repository)..refresh();
  @override
  void dispose() {
    model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) => Scaffold(
      appBar: AppBar(title: const Text('Bài của tôi')),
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
            itemCount: model.posts.length + 2,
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
                    if (!model.busy &&
                        model.error == null &&
                        model.posts.isEmpty)
                      const DataState(
                        title: 'Bạn chưa có bài viết',
                        message: 'Bài gửi duyệt sẽ được liệt kê tại đây.',
                      ),
                  ],
                );
              }
              if (index == model.posts.length + 1) {
                return model.hasNextPage
                    ? OutlinedButton(
                        onPressed: model.busy ? null : model.next,
                        child: const Text('Tải thêm'),
                      )
                    : const SizedBox.shrink();
              }
              final post = model.posts[index - 1];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        moderationLabel(post.status),
                        style: AppTypography.label.copyWith(
                          color: post.status == 'PENDING'
                              ? AppColors.attention
                              : AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(post.title, style: AppTypography.title),
                      const SizedBox(height: 8),
                      Text(post.content),
                      const SizedBox(height: 12),
                      Text(
                        'Ghi nhận: ${communityTime(post.observedAt)}',
                        style: AppTypography.secondary,
                      ),
                      if (post.moderationReason != null)
                        Text(
                          'Lý do: ${post.moderationReason}',
                          style: AppTypography.secondary,
                        ),
                      Text(
                        'Ảnh đã gửi: ${post.media.length}',
                        style: AppTypography.secondary,
                      ),
                      if (post.media.isNotEmpty)
                        ExpansionTile(
                          title: const Text('Xem ảnh đã gửi'),
                          children: [
                            for (final media in post.media)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: PostPhoto(
                                  key: ValueKey(
                                    'my-photo-${post.id}-${media.id}',
                                  ),
                                  repository: widget.repository,
                                  postId: post.id,
                                  mediaId: media.id,
                                ),
                              ),
                          ],
                        ),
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
