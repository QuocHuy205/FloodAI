import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/fluid_web_theme.dart';
import '../../../../core/theme/mobile_theme.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../../../shared/widgets/fluid_controls.dart';
import '../../../../shared/widgets/fluid_web.dart';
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

String communityTime(DateTime time) => kIsWeb
    ? '${WeatherFormat.timestamp(time, 'Asia/Ho_Chi_Minh')} · giờ VN'
    : '${WeatherFormat.timestamp(time, 'UTC')} UTC';

class CommunityPostCard extends StatelessWidget {
  const CommunityPostCard({
    super.key,
    required this.post,
    required this.repository,
    required this.onOpen,
    this.onReport,
    this.feed = false,
    this.areaLabel,
    this.onPhoto,
  });
  final CommunityPost post;
  final CommunityRepository repository;
  final VoidCallback onOpen;
  final VoidCallback? onReport;
  final bool feed;
  final String? areaLabel;
  final VoidCallback? onPhoto;

  Widget _mobileCard(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    const corners = BorderRadius.all(Radius.circular(18));
    return Material(
      color: MobileColors.surface,
      borderRadius: corners,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        excludeFromSemantics: true,
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 8, 2),
              child: Row(
                children: [
                  Expanded(
                    child: MobilePostByline(post: post, area: areaLabel),
                  ),
                  if (onReport != null)
                    PopupMenuButton<String>(
                      tooltip: 'Tùy chọn bài viết ${post.id}',
                      icon: const Icon(Icons.more_horiz_rounded),
                      onSelected: (_) => onReport!(),
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'report',
                          child: Text('Báo cáo bài viết'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            InkWell(
              key: ValueKey('post-preview-${post.id}'),
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.title,
                      style: theme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      post.content,
                      style: theme.bodyMedium?.copyWith(
                        color: MobileColors.secondary,
                        height: 1.45,
                      ),
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
            if (post.media.isNotEmpty)
              PostPhoto(
                key: ValueKey('photo-${post.id}-${post.media.first.id}'),
                repository: repository,
                postId: post.id,
                mediaId: post.media.first.id,
                flushEdges: true,
                onOpen: onPhoto,
              ),
            if (feed)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 2, 8, 2),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      post.publishedAt == null
                          ? 'Chưa có giờ xuất bản'
                          : 'Xuất bản ${communityTime(post.publishedAt!)}',
                      style: theme.bodySmall?.copyWith(
                        color: MobileColors.secondary,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: onOpen,
                      icon: const Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 18,
                      ),
                      label: const Text('Bình luận'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _webFeed(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final name = post.author.displayName.trim();
    final initials = name
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first.toUpperCase())
        .join();
    return FluidSurface(
      padding: EdgeInsets.zero,
      child: InkWell(
        key: ValueKey('post-preview-${post.id}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: FluidColors.soft,
                    foregroundColor: FluidColors.primary,
                    child: initials.isEmpty
                        ? const Icon(Icons.person_outline_rounded, size: 20)
                        : Text(
                            initials,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(name, style: theme.titleSmall),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: FluidColors.hover,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                child: Text(
                                  postTypeLabel(post.type),
                                  style: theme.labelSmall,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          [
                            if (areaLabel != null) areaLabel!,
                            'Ghi nhận ${communityTime(post.observedAt)}',
                          ].join(' · '),
                          style: theme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (onReport != null)
                    PopupMenuButton<String>(
                      tooltip: 'Tùy chọn bài viết ${post.id}',
                      icon: const Icon(Icons.more_horiz_rounded),
                      style: fluidIconActionStyle(),
                      position: PopupMenuPosition.under,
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
              const SizedBox(height: 12),
              Text(
                post.title,
                style: theme.titleMedium,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                post.content,
                style: theme.bodyMedium,
                maxLines: 4,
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
              const SizedBox(height: 10),
              const Divider(height: 1),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: onOpen,
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 17),
                  label: const Text('Bình luận'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => kIsWeb && feed
      ? _webFeed(context)
      : isFloodMobile
      ? _mobileCard(context)
      : AppSurface(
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
                        key: ValueKey(
                          'photo-${post.id}-${post.media.first.id}',
                        ),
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

class MobilePostByline extends StatelessWidget {
  const MobilePostByline({super.key, required this.post, this.area});

  final CommunityPost post;
  final String? area;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final initials = post.author.displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first.toUpperCase())
        .join();
    return Row(
      children: [
        ExcludeSemantics(
          child: CircleAvatar(
            radius: 17,
            foregroundColor: MobileColors.pressed,
            backgroundColor: MobileColors.soft,
            child: initials.isEmpty
                ? const Icon(Icons.person_outline_rounded, size: 19)
                : Text(
                    initials,
                    style: theme.labelMedium?.copyWith(
                      color: MobileColors.pressed,
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 7,
                runSpacing: 3,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(post.author.displayName, style: theme.titleSmall),
                  DecoratedBox(
                    decoration: const ShapeDecoration(
                      color: MobileColors.soft,
                      shape: StadiumBorder(),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      child: Text(
                        postTypeLabel(post.type),
                        style: theme.labelSmall?.copyWith(
                          color: MobileColors.pressed,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                [
                  if (area != null) area!,
                  'Ghi nhận ${communityTime(post.observedAt)}',
                ].join(' · '),
                style: theme.bodySmall?.copyWith(color: MobileColors.secondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
