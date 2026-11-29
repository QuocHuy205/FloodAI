import 'package:flutter/material.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../models/community.dart';

class CommunityHeader extends StatelessWidget {
  const CommunityHeader({
    super.key,
    required this.areaName,
    required this.type,
    required this.onArea,
    required this.onType,
    required this.onCompose,
    required this.authRestoring,
    this.onMine,
  });
  final String? areaName;
  final PostType? type;
  final VoidCallback onArea, onCompose;
  final ValueChanged<PostType?> onType;
  final bool authRestoring;
  final VoidCallback? onMine;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.surface,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final selector = TextButton.icon(
                key: const ValueKey('community-area'),
                onPressed: onArea,
                style: TextButton.styleFrom(
                  backgroundColor: AppColors.background,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(AppIcons.locationOnOutlined, size: 20),
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        areaName ?? 'Chọn khu vực',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Icon(AppIcons.expandMore, size: 20),
                  ],
                ),
              );
              if (constraints.maxWidth < 340 ||
                  MediaQuery.textScalerOf(context).scale(14) > 20) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Cộng đồng',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    selector,
                  ],
                );
              }
              return Row(
                children: [
                  Text(
                    'Cộng đồng',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: selector),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          const Text(
            'Thông tin do cộng đồng chia sẻ',
            style: AppTypography.body,
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final filter in <PostType?>[null, ...PostType.values])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: ValueKey('community-type-${filter?.value ?? 'ALL'}'),
                      label: Text(filter?.label ?? 'Tất cả'),
                      selected: type == filter,
                      showCheckmark: false,
                      onSelected: (_) => onType(filter),
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.background,
                      labelStyle: AppTypography.label.copyWith(
                        color: type == filter ? Colors.white : AppColors.text,
                      ),
                      side: BorderSide.none,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      shape: const StadiumBorder(),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const ValueKey('community-compose'),
            onPressed: authRestoring ? null : onCompose,
            icon: const Icon(AppIcons.editSquare),
            label: const Text('Đăng bài'),
          ),
          if (onMine != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onMine,
                child: const Text('Bài của tôi'),
              ),
            ),
        ],
      ),
    ),
  );
}
