import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import '../../core/theme/fluid_web_theme.dart';
import '../../shared/widgets/app_bottom_navigation.dart';
import '../../shared/widgets/flood_brand_art.dart';

class FloatingWebNavigation extends StatelessWidget {
  const FloatingWebNavigation({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    this.raised = false,
    this.locationName,
    this.accountName,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool raised;
  final String? locationName, accountName;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final compact =
          constraints.maxWidth < 1010 ||
          MediaQuery.textScalerOf(context).scale(14) > 16;
      final reduced = FluidLayout.reducedMotion(context);
      return SizedBox(
        height: 88,
        child: Align(
          alignment: Alignment.topCenter,
          child: AnimatedContainer(
            key: const ValueKey('fluid-web-navigation'),
            duration: reduced
                ? Duration.zero
                : const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: (constraints.maxWidth * .934).clamp(0, FluidLayout.maxWidth),
            height: raised ? 62 : 70,
            margin: const EdgeInsets.only(top: 16),
            padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 16),
            decoration: BoxDecoration(
              color: FluidColors.surface.withValues(alpha: raised ? .985 : .94),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(color: FluidColors.border),
              boxShadow: [
                BoxShadow(
                  color: FluidColors.text.withValues(
                    alpha: raised ? .095 : .055,
                  ),
                  blurRadius: raised ? 26 : 18,
                  offset: const Offset(0, 8),
                ),
                const BoxShadow(
                  color: Color(0x07142B3A),
                  blurRadius: 5,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Material(
              type: MaterialType.transparency,
              child: Row(
                children: [
                  SizedBox(
                    width: compact ? 42 : 182,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: InkWell(
                        onTap: () => onSelected(0),
                        borderRadius: BorderRadius.circular(12),
                        child: Tooltip(
                          message: 'FloodAI · Thời tiết',
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const FloodBrandMark(size: 34),
                                if (!compact) ...[
                                  const SizedBox(width: 10),
                                  const Text(
                                    'FloodAI',
                                    style: TextStyle(
                                      color: FluidColors.text,
                                      fontSize: 19,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -.65,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        primary: false,
                        child: _Destinations(
                          index: selectedIndex,
                          onSelected: onSelected,
                          compact: compact,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: compact ? 44 : 182,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (locationName case final location?
                            when !compact) ...[
                          Flexible(
                            child: Container(
                              decoration: const ShapeDecoration(
                                color: FluidColors.hover,
                                shape: StadiumBorder(),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.location_on_outlined,
                                    color: FluidColors.primary,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      location,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Semantics(
                          selected: selectedIndex == 4,
                          child: IconButton(
                            key: const ValueKey('fluid-tab-4'),
                            tooltip: 'Cá nhân',
                            onPressed: () => onSelected(4),
                            style: IconButton.styleFrom(
                              backgroundColor: selectedIndex == 4
                                  ? FluidColors.primary
                                  : FluidColors.hover,
                              foregroundColor: selectedIndex == 4
                                  ? Colors.white
                                  : FluidColors.active,
                            ),
                            icon: switch (accountName?.trim()) {
                              final String name when name.isNotEmpty => Text(
                                name.characters.first.toUpperCase(),
                                style: TextStyle(
                                  color: selectedIndex == 4
                                      ? Colors.white
                                      : FluidColors.primary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              _ => const Icon(
                                Icons.person_outline_rounded,
                                size: 20,
                              ),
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
      );
    },
  );
}

class _Destinations extends StatelessWidget {
  const _Destinations({
    required this.index,
    required this.onSelected,
    required this.compact,
  });

  final int index;
  final ValueChanged<int> onSelected;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final items = AppBottomNavigation.destinations.take(4);
    final style = TextStyle(
      fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
      fontSize: 14,
      fontWeight: FontWeight.w600,
    );
    final scaler = MediaQuery.textScalerOf(context);
    final duration = FluidLayout.reducedMotion(context)
        ? Duration.zero
        : FluidLayout.motion;
    final widths = items
        .map((item) {
          final text = TextPainter(
            text: TextSpan(text: item.$2, style: style),
            textDirection: Directionality.of(context),
            textScaler: scaler,
          )..layout();
          final width = text.width.ceilToDouble() + 27 + (compact ? 18 : 30);
          text.dispose();
          return width;
        })
        .toList(growable: false);
    final height = (scaler.scale(14) + 28).clamp(52.0, 60.0);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      role: SemanticsRole.tabBar,
      label: 'Điều hướng chính',
      child: Container(
        height: height,
        padding: const EdgeInsets.all(4),
        decoration: const ShapeDecoration(
          color: FluidColors.hover,
          shape: StadiumBorder(),
        ),
        child: Stack(
          children: [
            AnimatedPositionedDirectional(
              key: const ValueKey('fluid-sliding-indicator'),
              duration: duration,
              curve: Curves.easeOutCubic,
              start: widths
                  .take(index < widths.length ? index : widths.length - 1)
                  .fold<double>(0, (value, width) => value + width),
              width: widths[index < 4 ? index : 3],
              top: 0,
              bottom: 0,
              child: AnimatedOpacity(
                duration: duration,
                opacity: index < 4 ? 1 : 0,
                child: const DecoratedBox(
                  decoration: ShapeDecoration(
                    color: FluidColors.surface,
                    shape: StadiumBorder(
                      side: BorderSide(color: FluidColors.border),
                    ),
                    shadows: [
                      BoxShadow(
                        color: Color(0x11142B3A),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (i, item) in items.indexed)
                  SizedBox(
                    width: widths[i],
                    height: height - 8,
                    child: Semantics(
                      container: true,
                      label: item.$2,
                      role: SemanticsRole.tab,
                      selected: i == index,
                      child: InkWell(
                        key: ValueKey('fluid-tab-$i'),
                        onTap: () => onSelected(i),
                        borderRadius: BorderRadius.circular(24),
                        hoverColor: FluidColors.primary.withValues(alpha: .055),
                        focusColor: FluidColors.primary.withValues(alpha: .16),
                        child: TweenAnimationBuilder<Color?>(
                          duration: duration == Duration.zero
                              ? duration
                              : const Duration(milliseconds: 170),
                          tween: ColorTween(
                            end: i == index
                                ? FluidColors.active
                                : FluidColors.secondary,
                          ),
                          builder: (context, color, _) => Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                i == 0
                                    ? Icons.wb_cloudy_outlined
                                    : AppBottomNavigation.destinationIcon(i),
                                size: 19,
                                color: color,
                              ),
                              const SizedBox(width: 8),
                              ExcludeSemantics(
                                child: Text(
                                  item.$2,
                                  style: style.copyWith(
                                    color: color,
                                    fontWeight: i == index
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class FluidPageTransition extends StatefulWidget {
  const FluidPageTransition({
    super.key,
    required this.index,
    required this.reducedMotion,
    required this.child,
    this.duration = FluidLayout.pageMotion,
  });

  final int index;
  final bool reducedMotion;
  final Widget child;
  final Duration duration;

  @override
  State<FluidPageTransition> createState() => _FluidPageTransitionState();
}

class _FluidPageTransitionState extends State<FluidPageTransition>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: 1,
  );

  @override
  void didUpdateWidget(covariant FluidPageTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reducedMotion) {
      _controller.value = 1;
    } else if (oldWidget.index != widget.index) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (context, child) {
      final value = Curves.easeOutCubic.transform(_controller.value);
      return Opacity(
        opacity: .86 + .14 * value,
        child: Transform.translate(
          offset: Offset(0, 6 * (1 - value)),
          child: child,
        ),
      );
    },
  );
}
