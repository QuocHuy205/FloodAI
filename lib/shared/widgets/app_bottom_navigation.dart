import '../../core/theme/app_icons.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class AppBottomNavigation extends StatelessWidget {
  const AppBottomNavigation({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  static const destinations = [
    (AppIcons.partlyCloudy, 'Thời tiết'),
    (AppIcons.bookmarksOutlined, 'Khu vực'),
    (AppIcons.forumOutlined, 'Cộng đồng'),
    (AppIcons.waterOutlined, 'Sông ngòi'),
    (AppIcons.personOutline, 'Cá nhân'),
  ];
  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 768),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < destinations.length; i++)
                    Expanded(
                      child: Semantics(
                        selected: selectedIndex == i,
                        button: true,
                        label: destinations[i].$2,
                        child: InkWell(
                          key: ValueKey('tab-$i'),
                          onTap: () => onSelected(i),
                          child: Stack(
                            children: [
                              if (selectedIndex == i)
                                Positioned(
                                  top: 0,
                                  left: 16,
                                  right: 16,
                                  child: Container(
                                    height: 2,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                ),
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 64,
                                  minWidth: double.infinity,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                    vertical: 8,
                                  ),
                                  child: ExcludeSemantics(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          destinations[i].$1,
                                          size: 22,
                                          color: selectedIndex == i
                                              ? AppColors.primary
                                              : AppColors.secondaryText,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          destinations[i].$2,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 12,
                                            height: 16 / 12,
                                            fontWeight: FontWeight.w600,
                                            color: selectedIndex == i
                                                ? AppColors.primary
                                                : AppColors.secondaryText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
