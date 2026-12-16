import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_theme.dart';
import '../../../shared/widgets/mobile_sheet.dart';
import '../repositories/community_repository.dart';
import '../view_models/report_view_model.dart';

Future<bool?> showMobileReport({
  required BuildContext context,
  required WidgetBuilder builder,
  required bool barrierDismissible,
  required bool useRootNavigator,
}) => showMobileSheet<bool>(
  context,
  builder: builder,
  dismissible: barrierDismissible,
);

class ReportPostDialog extends StatefulWidget {
  const ReportPostDialog({
    super.key,
    this.postId,
    this.commentId,
    required this.repository,
    required this.ownerIsCurrent,
  }) : assert((postId == null) != (commentId == null));
  final int? postId, commentId;
  final CommunityRepository repository;
  final bool Function() ownerIsCurrent;
  @override
  State<ReportPostDialog> createState() => _ReportPostDialogState();
}

class _ReportPostDialogState extends State<ReportPostDialog> {
  final form = GlobalKey<FormState>();
  final reason = TextEditingController();
  late final model = ReportViewModel(
    widget.postId,
    widget.repository,
    widget.ownerIsCurrent,
    commentId: widget.commentId,
  );
  @override
  void dispose() {
    reason.dispose();
    model.dispose();
    super.dispose();
  }

  Future<void> send() async {
    if (!form.currentState!.validate()) return;
    await model.submit(reason.text);
    if (mounted && model.sent) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) {
      final title = Text(
        widget.commentId == null ? 'Báo cáo bài viết' : 'Báo cáo bình luận',
      );
      final content = Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Báo cáo sẽ được xem xét và không tự động gỡ nội dung.',
              style: AppTypography.secondary,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('report-reason'),
              controller: reason,
              enabled: !model.busy && !model.uncertain,
              maxLines: 4,
              maxLength: 1000,
              decoration: const InputDecoration(labelText: 'Lý do báo cáo'),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Nhập lý do báo cáo.' : null,
            ),
            if (model.error != null)
              Text(
                model.uncertain
                    ? 'Chưa xác nhận được kết quả gửi. Vui lòng không gửi lại để tránh trùng báo cáo.'
                    : model.error!.message,
                style: const TextStyle(color: AppColors.error),
              ),
            if (model.busy) const LinearProgressIndicator(),
          ],
        ),
      );
      final actions = <Widget>[
        TextButton(
          onPressed: model.busy ? null : () => Navigator.pop(context),
          child: const Text('Đóng'),
        ),
        FilledButton(
          onPressed: model.busy || model.uncertain ? null : send,
          child: const Text('Gửi báo cáo'),
        ),
      ];
      return PopScope(
        canPop: !model.busy,
        child: isFloodMobile
            ? MobileSheetContent(
                title: title,
                content: content,
                actions: actions,
              )
            : AlertDialog(
                title: title,
                content: SingleChildScrollView(child: content),
                actions: actions,
              ),
      );
    },
  );
}
