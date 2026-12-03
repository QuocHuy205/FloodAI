import 'package:flutter/material.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/mobile_theme.dart';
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

  Widget _mobile(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final headline = Text('Cộng đồng', style: theme.headlineMedium);
              final actions = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: TextButton.icon(
                      key: const ValueKey('community-area'),
                      onPressed: onArea,
                      style: TextButton.styleFrom(
                        backgroundColor: MobileColors.surface,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      icon: const Icon(Icons.location_on_outlined, size: 19),
                      label: Text(
                        areaName == null
                            ? 'Chọn khu vực'
                            : 'Khu vực: $areaName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  if (onMine != null) ...[
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'Bài của tôi',
                      onPressed: onMine,
                      style: IconButton.styleFrom(
                        backgroundColor: MobileColors.surface,
                      ),
                      icon: const Icon(Icons.article_outlined, size: 21),
                    ),
                  ],
                ],
              );
              if (constraints.maxWidth < 350 ||
                  MediaQuery.textScalerOf(context).scale(14) > 19) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [headline, const SizedBox(height: 6), actions],
                );
              }
              return Row(
                children: [
                  headline,
                  const SizedBox(width: 10),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: actions,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          DecoratedBox(
            decoration: const ShapeDecoration(
              color: Color(0xFFEBF0F5),
              shape: StadiumBorder(),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  for (final filter in <PostType?>[null, ...PostType.values])
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: ChoiceChip(
                        key: ValueKey(
                          'community-type-${filter?.value ?? 'ALL'}',
                        ),
                        label: Text(filter?.label ?? 'Tất cả'),
                        selected: type == filter,
                        showCheckmark: false,
                        side: BorderSide.none,
                        backgroundColor: Colors.transparent,
                        selectedColor: MobileColors.surface,
                        shape: const StadiumBorder(),
                        labelStyle: theme.labelMedium?.copyWith(
                          color: type == filter
                              ? MobileColors.pressed
                              : MobileColors.secondary,
                          fontWeight: type == filter
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onSelected: (_) => onType(filter),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Row(
            children: [
              Icon(
                Icons.verified_user_outlined,
                size: 16,
                color: MobileColors.secondary,
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Nội dung đã duyệt · Chưa xác minh khoa học',
                  style: TextStyle(fontSize: 12, color: MobileColors.secondary),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => isFloodMobile
      ? _mobile(context)
      : ColoredBox(
          color: AppColors.surface,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final selector = OutlinedButton.icon(
                      key: const ValueKey('community-area'),
                      onPressed: onArea,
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
                      for (final filter in <PostType?>[
                        null,
                        ...PostType.values,
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            key: ValueKey(
                              'community-type-${filter?.value ?? 'ALL'}',
                            ),
                            label: Text(filter?.label ?? 'Tất cả'),
                            selected: type == filter,
                            showCheckmark: false,
                            onSelected: (_) => onType(filter),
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
