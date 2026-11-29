import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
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
  @override
  Widget build(BuildContext context) => AppSurface(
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
          FilledButton(onPressed: onSignIn, child: const Text('Đăng nhập')),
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
