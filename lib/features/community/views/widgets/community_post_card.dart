import 'package:flutter/material.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../../weather/presentation/weather_format.dart';
import '../../models/community.dart';
import '../../repositories/community_repository.dart';
import 'post_photo.dart';

String postTypeLabel(String type) {
  for (final value in PostType.values) {
    if (value.value == type) return value.label;
  }
  return 'Chưa xác định loại bài';
}

String communityTime(DateTime time) =>
    '${WeatherFormat.timestamp(time, 'UTC')} UTC';

class CommunityPostCard extends StatelessWidget {
  const CommunityPostCard({
    super.key,
    required this.post,
    required this.repository,
    required this.onOpen,
    this.onReport,
    this.feed = false,
    this.areaLabel,
  });
  final CommunityPost post;
  final CommunityRepository repository;
  final VoidCallback onOpen;
  final VoidCallback? onReport;
  final bool feed;
  final String? areaLabel;
  @override
  Widget build(BuildContext context) => AppSurface(
    padding: EdgeInsets.zero,
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('post-preview-${post.id}'),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Icon(
                          AppIcons.personOutline,
                          color: AppColors.primary,
                          size: 24,
                        ),
                        Text(
                          post.author.displayName,
                          style: AppTypography.label,
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            postTypeLabel(post.type),
                            style: AppTypography.label,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (onReport != null)
                    PopupMenuButton<String>(
                      tooltip: 'Tùy chọn bài viết ${post.id}',
                      icon: const Icon(AppIcons.moreVert),
                      onSelected: (_) => onReport!(),
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: 'report',
                          child: Text('Báo cáo bài viết'),
                        ),
                      ],
                    ),
                ],
              ),
              if (feed && areaLabel != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(areaLabel!, style: AppTypography.secondary),
                ),
              const SizedBox(height: 12),
              Text(
                post.title,
                style: AppTypography.title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Text(
                post.content,
                style: AppTypography.body.copyWith(
                  color: AppColors.secondaryText,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              if (post.media.isNotEmpty) ...[
                const SizedBox(height: 12),
                PostPhoto(
                  key: ValueKey('photo-${post.id}-${post.media.first.id}'),
                  repository: repository,
                  postId: post.id,
                  mediaId: post.media.first.id,
                ),
              ],
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 8),
              Text(
                'Ghi nhận: ${communityTime(post.observedAt)}',
                style: AppTypography.secondary,
              ),
              Text(
                post.publishedAt == null
                    ? 'Chưa có thời gian xuất bản'
                    : 'Xuất bản: ${communityTime(post.publishedAt!)}',
                style: AppTypography.secondary,
              ),
              if (feed)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: TextButton.icon(
                    onPressed: onOpen,
                    icon: const Icon(AppIcons.forumOutlined, size: 18),
                    label: const Text('Xem bài viết'),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
