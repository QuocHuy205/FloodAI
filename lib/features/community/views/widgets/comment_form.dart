import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/mobile_theme.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../../../shared/widgets/data_state.dart';
import '../../view_models/post_comments_view_model.dart';

class CommentForm extends StatelessWidget {
  const CommentForm({
    super.key,
    required this.model,
    required this.controller,
    required this.signedIn,
    required this.restoring,
    required this.onSignIn,
    required this.onSubmit,
    required this.onMine,
    required this.onChanged,
  });
  final PostCommentsViewModel model;
  final TextEditingController controller;
  final bool signedIn, restoring;
  final VoidCallback onSignIn, onSubmit, onMine;
  final ValueChanged<String> onChanged;

  Widget _mobile(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    if (restoring) return const SkeletonBlock(height: 56);
    if (!signedIn) {
      return Card(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: MobileColors.surface,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text('Đăng nhập để bình luận', style: theme.bodyMedium),
              TextButton(onPressed: onSignIn, child: const Text('Đăng nhập')),
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('comment-input'),
                controller: controller,
                enabled: !model.sending && !model.uncertain,
                maxLines: 4,
                minLines: 1,
                maxLength: 2000,
                onChanged: onChanged,
                decoration: const InputDecoration(
                  hintText: 'Viết bình luận…',
                  labelText: 'Nội dung bình luận',
                  floatingLabelBehavior: FloatingLabelBehavior.never,
                  fillColor: MobileColors.surface,
                  filled: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              key: const ValueKey('comment-submit'),
              tooltip: 'Gửi bình luận',
              style: IconButton.styleFrom(
                minimumSize: const Size(48, 48),
                backgroundColor: MobileColors.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: model.sending || model.uncertain ? null : onSubmit,
              icon: model.sending
                  ? const SizedBox.square(
                      dimension: 19,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_rounded, size: 22),
            ),
          ],
        ),
        if (model.sendError case final error?)
          InlineNotice(
            message: model.uncertain
                ? 'Chưa xác nhận được kết quả gửi. Kiểm tra bình luận của tôi; không gửi lại cùng nội dung để tránh trùng.'
                : error.message,
          ),
        if (model.receipt case final message?)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(message, style: theme.bodySmall),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: model.sending ? null : onMine,
            child: const Text('Bình luận của tôi'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => isFloodMobile
      ? _mobile(context)
      : AppSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Viết bình luận', style: AppTypography.title),
              const SizedBox(height: 8),
              if (restoring)
                const LinearProgressIndicator()
              else if (!signedIn) ...[
                const Text('Đăng nhập để bình luận', style: AppTypography.body),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: onSignIn,
                  child: const Text('Đăng nhập'),
                ),
              ] else ...[
                const Text(
                  'Chia sẻ thêm thông tin liên quan đến bài viết.',
                  style: AppTypography.secondary,
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey('comment-input'),
                  controller: controller,
                  enabled: !model.sending && !model.uncertain,
                  maxLines: 4,
                  maxLength: 2000,
                  onChanged: onChanged,
                  decoration: const InputDecoration(
                    labelText: 'Nội dung bình luận',
                    hintText: 'Chia sẻ thêm tình hình thực tế tại khu vực…',
                  ),
                ),
                if (model.sendError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: InlineNotice(
                      message: model.uncertain
                          ? 'Chưa xác nhận được kết quả gửi. Kiểm tra bình luận của tôi; không gửi lại cùng nội dung để tránh trùng.'
                          : model.sendError!.message,
                    ),
                  ),
                if (model.receipt != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(model.receipt!, style: AppTypography.secondary),
                  ),
                const SizedBox(height: 12),
                if (model.sending) const LinearProgressIndicator(),
                FilledButton(
                  key: const ValueKey('comment-submit'),
                  onPressed: model.sending || model.uncertain ? null : onSubmit,
                  child: Text(model.sending ? 'Đang gửi…' : 'Gửi bình luận'),
                ),
                TextButton(
                  onPressed: model.sending ? null : onMine,
                  child: const Text('Bình luận của tôi'),
                ),
              ],
            ],
          ),
        );
}
