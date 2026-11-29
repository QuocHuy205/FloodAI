import 'package:flutter/material.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../models/community.dart';
import 'community_post_card.dart';
import '../../presentation/community_status.dart';

class CommentTile extends StatelessWidget {
  const CommentTile({
    super.key,
    required this.comment,
    this.onReport,
    this.own = false,
  });
  final CommunityComment comment;
  final VoidCallback? onReport;
  final bool own;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(comment.author.displayName, style: AppTypography.label),
                  Text(
                    'Gửi lúc ${communityTime(comment.createdAt)}',
                    style: AppTypography.secondary.copyWith(
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            if (onReport != null)
              PopupMenuButton<String>(
                tooltip: 'Tùy chọn bình luận ${comment.id}',
                icon: const Icon(AppIcons.moreVert),
                onSelected: (_) => onReport!(),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'report',
                    child: Text('Báo cáo bình luận'),
                  ),
                ],
              ),
          ],
        ),
        if (own)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              moderationLabel(comment.status),
              style: AppTypography.label.copyWith(
                color: comment.status == 'PENDING'
                    ? AppColors.attention
                    : AppColors.secondary,
              ),
            ),
          ),
        const SizedBox(height: 8),
        Text(comment.content, style: AppTypography.body),
        if (own && comment.moderationReason != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Lý do: ${comment.moderationReason}',
              style: AppTypography.secondary,
            ),
          ),
      ],
    ),
  );
}
