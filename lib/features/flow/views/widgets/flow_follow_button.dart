import 'package:flutter/material.dart';
import '../../view_models/flow_view_models.dart';

class FlowFollowButton extends StatelessWidget {
  const FlowFollowButton({
    super.key,
    required this.model,
    required this.type,
    required this.code,
    required this.onSignIn,
  });
  final FlowFollowsViewModel model;
  final String type, code;
  final VoidCallback onSignIn;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) {
      if (!model.signedIn) {
        return TextButton.icon(
          onPressed: onSignIn,
          icon: const Icon(Icons.bookmark_border),
          label: const Text('Đăng nhập để theo dõi'),
        );
      }
      if (model.error != null && !model.loaded) {
        return TextButton(
          onPressed: model.busy || model.saving.isNotEmpty
              ? null
              : model.refresh,
          child: const Text('Tải lại trạng thái theo dõi'),
        );
      }
      final saved = model.contains(type, code);
      final pending = model.busy || model.saving.isNotEmpty || !model.loaded;
      return TextButton.icon(
        onPressed: pending ? null : () => model.toggle(type, code),
        icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
        label: Text(
          pending
              ? 'Đang cập nhật…'
              : saved
              ? 'Bỏ theo dõi'
              : 'Theo dõi',
        ),
      );
    },
  );
}
