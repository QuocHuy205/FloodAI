import 'package:flutter/material.dart';
import '../../view_models/flow_view_models.dart';

class FlowFollowButton extends StatelessWidget {
  const FlowFollowButton({
    super.key,
    required this.model,
    required this.type,
    required this.code,
    required this.onSignIn,
    this.iconOnly = false,
  });
  final FlowFollowsViewModel model;
  final String type, code;
  final VoidCallback onSignIn;
  final bool iconOnly;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) {
      if (!model.signedIn) {
        if (iconOnly) {
          return IconButton.filledTonal(
            tooltip: 'Đăng nhập để theo dõi',
            onPressed: onSignIn,
            icon: const Icon(Icons.bookmark_border),
          );
        }
        return TextButton.icon(
          onPressed: onSignIn,
          icon: const Icon(Icons.bookmark_border),
          label: const Text('Đăng nhập để theo dõi'),
        );
      }
      if (model.error != null && !model.loaded) {
        if (iconOnly) {
          return IconButton.filledTonal(
            tooltip: 'Tải lại trạng thái theo dõi',
            onPressed: model.busy || model.saving.isNotEmpty
                ? null
                : model.refresh,
            icon: const Icon(Icons.refresh_rounded),
          );
        }
        return TextButton(
          onPressed: model.busy || model.saving.isNotEmpty
              ? null
              : model.refresh,
          child: const Text('Tải lại trạng thái theo dõi'),
        );
      }
      final saved = model.contains(type, code);
      final pending = model.busy || model.saving.isNotEmpty || !model.loaded;
      if (iconOnly) {
        return IconButton.filledTonal(
          tooltip: pending
              ? 'Đang cập nhật'
              : saved
              ? 'Bỏ theo dõi'
              : 'Theo dõi',
          isSelected: saved,
          onPressed: pending ? null : () => model.toggle(type, code),
          icon: const Icon(Icons.bookmark_border),
          selectedIcon: const Icon(Icons.bookmark),
        );
      }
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
