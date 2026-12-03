import 'package:flutter/material.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/mobile_theme.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../models/community.dart';
import '../../repositories/community_repository.dart';
import 'community_post_card.dart';
import 'post_photo.dart';

class PostDetailContent extends StatelessWidget {
  const PostDetailContent({
    super.key,
    required this.post,
    required this.repository,
    required this.areaName,
    required this.onAreaRetry,
    required this.onPhoto,
  });
  final CommunityPost post;
  final CommunityRepository repository;
  final String? areaName;
  final VoidCallback? onAreaRetry;
  final ValueChanged<PostMedia> onPhoto;

  Widget _mobile(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: ColoredBox(
        color: MobileColors.surface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(15, 15, 15, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MobilePostByline(
                    post: post,
                    area: areaName ?? 'Chưa tải được tên khu vực',
                  ),
                  if (onAreaRetry != null)
                    TextButton(
                      onPressed: onAreaRetry,
                      child: const Text('Tải lại tên khu vực'),
                    ),
                  const SizedBox(height: 14),
                  Text(post.title, style: theme.titleLarge),
                  const SizedBox(height: 7),
                  Text(
                    post.content,
                    style: theme.bodyMedium?.copyWith(height: 1.5),
                  ),
                ],
              ),
            ),
            for (final media in post.media) ...[
              PostPhoto(
                key: ValueKey('detail-photo-${post.id}-${media.id}'),
                repository: repository,
                postId: post.id,
                mediaId: media.id,
                thumbnail: false,
                flushEdges: true,
                onOpen: () => onPhoto(media),
              ),
              if (media != post.media.last) const SizedBox(height: 2),
            ],
            Padding(
              padding: const EdgeInsets.all(14),
              child: Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  const Text(
                    'Thông tin cộng đồng · Chưa xác minh khoa học',
                    style: TextStyle(
                      fontSize: 12,
                      color: MobileColors.secondary,
                    ),
                  ),
                  if (post.publishedAt != null)
                    Text(
                      'Xuất bản ${communityTime(post.publishedAt!)}',
                      style: theme.bodySmall?.copyWith(
                        color: MobileColors.secondary,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => isFloodMobile
      ? _mobile(context)
      : AppSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.primaryContainer,
                    child: Icon(
                      AppIcons.personOutline,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          post.author.displayName,
                          style: AppTypography.label,
                        ),
                        Text(
                          post.publishedAt == null
                              ? 'Chưa có thời gian xuất bản'
                              : 'Xuất bản: ${communityTime(post.publishedAt!)}',
                          style: AppTypography.secondary.copyWith(
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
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
              ),
              const SizedBox(height: 8),
              const Text(
                'Thông tin cộng đồng · Chưa xác minh khoa học',
                style: AppTypography.secondary,
              ),
              const SizedBox(height: 16),
              Text(post.title, style: AppTypography.heading),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(AppIcons.locationOnOutlined, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      areaName ?? 'Chưa tải được tên khu vực',
                      style: AppTypography.secondary,
                    ),
                  ),
                ],
              ),
              if (onAreaRetry != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: onAreaRetry,
                    child: const Text('Tải lại tên khu vực'),
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                'Ghi nhận: ${communityTime(post.observedAt)}',
                style: AppTypography.secondary,
              ),
              const SizedBox(height: 16),
              Text(post.content, style: AppTypography.body),
              for (final media in post.media) ...[
                const SizedBox(height: 16),
                PostPhoto(
                  key: ValueKey('detail-photo-${post.id}-${media.id}'),
                  repository: repository,
                  postId: post.id,
                  mediaId: media.id,
                  thumbnail: false,
                  onOpen: () => onPhoto(media),
                ),
              ],
            ],
          ),
        );
}
