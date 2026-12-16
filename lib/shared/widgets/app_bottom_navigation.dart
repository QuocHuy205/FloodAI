import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/mobile_theme.dart';

class AppBottomNavigation extends StatelessWidget {
  const AppBottomNavigation({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    this.reduceMotion = false,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool reduceMotion;

  static const destinations = [
    (AppIcons.partlyCloudy, 'Thời tiết'),
    (AppIcons.bookmarksOutlined, 'Khu vực'),
    (AppIcons.forumOutlined, 'Cộng đồng'),
    (AppIcons.waterOutlined, 'Sông ngòi'),
    (AppIcons.personOutline, 'Cá nhân'),
  ];

  static const _webIcons = [
    Icons.wb_cloudy_outlined,
    Icons.bookmarks_outlined,
    Icons.forum_outlined,
    Icons.water,
    Icons.person_outline_rounded,
  ];

  static const _androidIcons = [
    Icons.wb_sunny_outlined,
    Icons.bookmark_border_rounded,
    Icons.forum_outlined,
    Icons.water_rounded,
    Icons.person_outline_rounded,
  ];

  static IconData destinationIcon(int index) => kIsWeb
      ? _webIcons[index]
      : isFloodMobile
      ? _androidIcons[index]
      : destinations[index].$1;

  static const _barHeight = 72.0;
  static const _pillHeight = 30.0;
  static const _pillTop = 10.0;
  static const _slideDuration = Duration(milliseconds: 200);
  static const _selectionDuration = Duration(milliseconds: 150);

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.viewInsetsOf(context).bottom > 0) {
      return const SizedBox.shrink();
    }

    final reduceMotion =
        this.reduceMotion ||
        MediaQuery.disableAnimationsOf(context) ||
        (isFloodMobile && MobileMotion.reduced(context));
    final sideMargin = MediaQuery.sizeOf(context).width < 380
        ? (isFloodMobile ? 12.0 : 14.0)
        : 16.0;
    final labelStyle = Theme.of(context).textTheme.labelSmall!.copyWith(
      letterSpacing: 0,
      fontWeight: MediaQuery.boldTextOf(context)
          ? FontWeight.w700
          : FontWeight.w600,
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(sideMargin, 0, sideMargin, AppSpacing.sm),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SizedBox(
              height: isFloodMobile ? 64 : _barHeight,
              child: RepaintBoundary(
                child: Semantics(
                  container: true,
                  explicitChildNodes: true,
                  role: SemanticsRole.tabBar,
                  child: Container(
                    decoration: isFloodMobile
                        ? BoxDecoration(
                            borderRadius: BorderRadius.circular(40),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x1414232D),
                                offset: Offset(0, 4),
                                blurRadius: 20,
                              ),
                            ],
                          )
                        : null,
                    child: Material(
                      key: const ValueKey('bottom-navigation-surface'),
                      color: isFloodMobile ? Colors.white : AppColors.surface,
                      surfaceTintColor: Colors.transparent,
                      shadowColor: AppColors.text.withValues(
                        alpha: isFloodMobile ? .16 : .22,
                      ),
                      elevation: isFloodMobile ? 0 : 3,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(
                          Radius.circular(AppRadii.surface * 2),
                        ),
                        side: BorderSide(color: AppColors.navigationBorder),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Positioned(
                            top: isFloodMobile ? 5 : _pillTop,
                            left: 0,
                            right: 0,
                            height: isFloodMobile ? 54 : _pillHeight,
                            child: _SlidingPill(
                              selectedIndex: selectedIndex,
                              reduceMotion: reduceMotion,
                            ),
                          ),
                          Material(
                            type: MaterialType.transparency,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (
                                  var index = 0;
                                  index < destinations.length;
                                  index++
                                )
                                  Expanded(
                                    child: _Destination(
                                      index: index,
                                      selected: selectedIndex == index,
                                      reduceMotion: reduceMotion,
                                      labelStyle: labelStyle,
                                      onTap: () {
                                        if (selectedIndex == index) return;
                                        onSelected(index);
                                        unawaited(
                                          HapticFeedback.selectionClick(),
                                        );
                                      },
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SlidingPill extends StatelessWidget {
  const _SlidingPill({required this.selectedIndex, required this.reduceMotion});

  final int selectedIndex;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context) == TextDirection.ltr
        ? 1.0
        : -1.0;
    return IgnorePointer(
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: 1 / AppBottomNavigation.destinations.length,
          child: AnimatedSlide(
            key: ValueKey(reduceMotion),
            offset: Offset(selectedIndex * direction, 0),
            duration: reduceMotion
                ? Duration.zero
                : isFloodMobile
                ? MobileMotion.indicator
                : AppBottomNavigation._slideDuration,
            curve: isFloodMobile ? MobileMotion.ease : Curves.easeOutCubic,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isFloodMobile ? 4 : AppSpacing.xs,
              ),
              child: Center(
                child: SizedBox(
                  key: ValueKey('bottom-navigation-pill'),
                  width: isFloodMobile ? double.infinity : 52,
                  height: isFloodMobile ? 54 : AppBottomNavigation._pillHeight,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: isFloodMobile
                          ? MobileSpec.selectedSurface
                          : AppColors.primaryContainer,
                      shape: const StadiumBorder(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Destination extends StatelessWidget {
  const _Destination({
    required this.index,
    required this.selected,
    required this.reduceMotion,
    required this.labelStyle,
    required this.onTap,
  });

  final int index;
  final bool selected;
  final bool reduceMotion;
  final TextStyle labelStyle;
  final VoidCallback onTap;

  static final overlay = WidgetStateProperty.resolveWith<Color?>((states) {
    if (states.contains(WidgetState.pressed)) {
      return AppColors.primary.withValues(alpha: .12);
    }
    if (states.contains(WidgetState.focused)) {
      return AppColors.primary.withValues(alpha: .18);
    }
    if (states.contains(WidgetState.hovered)) {
      return AppColors.primary.withValues(alpha: .06);
    }
    return null;
  });

  @override
  Widget build(BuildContext context) {
    final label = AppBottomNavigation.destinations[index].$2;
    final selection = selected ? 1.0 : 0.0;
    return MergeSemantics(
      child: Semantics(
        role: SemanticsRole.tab,
        selected: selected,
        label: label,
        inMutuallyExclusiveGroup: true,
        child: Tooltip(
          message: label,
          excludeFromSemantics: true,
          child: InkWell(
            key: ValueKey('tab-$index'),
            onTap: onTap,
            enableFeedback: false,
            borderRadius: const BorderRadius.all(
              Radius.circular(AppRadii.surface),
            ),
            splashFactory: NoSplash.splashFactory,
            overlayColor: overlay,
            child: ExcludeSemantics(
              child: TweenAnimationBuilder<double>(
                key: ValueKey(reduceMotion),
                tween: Tween(begin: selection, end: selection),
                duration: reduceMotion
                    ? Duration.zero
                    : isFloodMobile
                    ? MobileMotion.control
                    : AppBottomNavigation._selectionDuration,
                curve: Curves.easeOut,
                builder: (context, value, _) {
                  final color = Color.lerp(
                    AppColors.inactive,
                    isFloodMobile ? MobileSpec.selectedText : AppColors.primary,
                    value,
                  );
                  return Column(
                    children: [
                      SizedBox(
                        height: isFloodMobile
                            ? 6
                            : AppBottomNavigation._pillTop,
                      ),
                      SizedBox(
                        height: isFloodMobile
                            ? 26
                            : AppBottomNavigation._pillHeight,
                        child: Center(
                          child: Transform.scale(
                            scale: isFloodMobile ? 1 : 1 + .08 * value,
                            child: Icon(
                              AppBottomNavigation.destinationIcon(index),
                              size: isFloodMobile ? 20 : 22,
                              color: color,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: isFloodMobile ? 3 : AppSpacing.xs),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1),
                        child: SizedBox(
                          height: 22,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.topCenter,
                            child: Text(
                              label,
                              maxLines: 1,
                              softWrap: false,
                              style: labelStyle.copyWith(
                                color: color,
                                fontSize: isFloodMobile ? 11 : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
