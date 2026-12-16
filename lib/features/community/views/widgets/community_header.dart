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
      padding: const EdgeInsets.fromLTRB(
        MobileSpec.margin,
        16,
        MobileSpec.margin,
        6,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('Cộng đồng', style: theme.headlineMedium)),
              if (onMine != null)
                IconButton(
                  tooltip: 'Bài viết của tôi',
                  onPressed: onMine,
                  icon: const Icon(Icons.article_outlined, size: 21),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const ValueKey('community-area'),
              onPressed: onArea,
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                padding: EdgeInsets.zero,
              ),
              icon: const Icon(Icons.location_on_outlined, size: 19),
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: Text(areaName ?? 'Chọn khu vực')),
                  const SizedBox(width: 6),
                  const Icon(Icons.expand_more_rounded, size: 18),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          _MobileFeedTabs(selected: type, onSelected: onType),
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

class _MobileFeedTabs extends StatefulWidget {
  const _MobileFeedTabs({required this.selected, required this.onSelected});
  final PostType? selected;
  final ValueChanged<PostType?> onSelected;

  @override
  State<_MobileFeedTabs> createState() => _MobileFeedTabsState();
}

class _MobileFeedTabsState extends State<_MobileFeedTabs>
    with TickerProviderStateMixin {
  static const _types = <PostType?>[null, ...PostType.values];
  late TabController _controller;
  bool? _reduced;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MobileMotion.reduced(context);
    if (_reduced == reduced) return;
    if (_reduced != null) _controller.dispose();
    _reduced = reduced;
    _controller = TabController(
      length: _types.length,
      initialIndex: _types.indexOf(widget.selected),
      vsync: this,
      animationDuration: reduced ? Duration.zero : MobileMotion.indicator,
    );
  }

  @override
  void didUpdateWidget(covariant _MobileFeedTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    final index = _types.indexOf(widget.selected);
    if (index == _controller.index) return;
    _controller.animateTo(
      index,
      curve: MobileMotion.ease,
      duration: MobileMotion.reduced(context)
          ? Duration.zero
          : MobileMotion.indicator,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TabBar(
    controller: _controller,
    isScrollable: true,
    tabAlignment: TabAlignment.start,
    padding: EdgeInsets.zero,
    labelPadding: const EdgeInsetsDirectional.only(end: 16),
    labelStyle: MobileSpec.label,
    labelColor: MobileSpec.ink,
    unselectedLabelColor: MobileSpec.muted,
    indicatorColor: MobileColors.primary,
    dividerColor: MobileSpec.divider,
    onTap: (index) {
      widget.onSelected(_types[index]);
    },
    tabs: [
      for (final filter in _types)
        Tab(
          key: ValueKey('community-type-${filter?.value ?? 'ALL'}'),
          height: 48,
          text: filter?.label ?? 'Tất cả',
        ),
    ],
  );
}
