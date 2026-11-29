import 'package:flutter/material.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../models/community.dart';

class PostAttachments extends StatelessWidget {
  const PostAttachments({
    super.key,
    required this.images,
    required this.locked,
    required this.picking,
    required this.hasRecovered,
    required this.onPick,
    required this.onRecover,
    required this.onRemove,
    this.error,
  });
  final List<UploadImage> images;
  final bool locked, picking, hasRecovered;
  final String? error;
  final VoidCallback onPick, onRecover;
  final ValueChanged<int> onRemove;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('Ảnh đính kèm — Không bắt buộc', style: AppTypography.label),
      const SizedBox(height: 8),
      const Text(
        'Tối đa 5 ảnh JPEG, PNG hoặc WebP; mỗi ảnh tối đa 5 MiB.',
        style: AppTypography.secondary,
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var i = 0; i < images.length; i++)
            SizedBox(
              width: 112,
              height: 112,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      images[i].bytes,
                      fit: BoxFit.cover,
                      cacheWidth: 224,
                      errorBuilder: (_, error, stack) =>
                          const Center(child: Text('Ảnh không hợp lệ')),
                    ),
                  ),
                  if (!locked)
                    Align(
                      alignment: Alignment.topRight,
                      child: IconButton.filled(
                        tooltip: 'Bỏ ảnh ${i + 1}',
                        onPressed: () => onRemove(i),
                        icon: const Icon(AppIcons.close),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
      if (!locked)
        OutlinedButton.icon(
          onPressed: picking || images.length >= 5 ? null : onPick,
          icon: const Icon(AppIcons.addPhotoAlternate),
          label: Text(picking ? 'Đang chọn ảnh…' : 'Thêm ảnh'),
        ),
      if (hasRecovered && !locked)
        TextButton(
          onPressed: onRecover,
          child: const Text('Khôi phục ảnh đã chọn trước đó'),
        ),
      if (error != null)
        Text(error!, style: const TextStyle(color: AppColors.error)),
    ],
  );
}
