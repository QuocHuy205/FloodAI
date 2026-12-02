import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/fluid_web_theme.dart';

class AppSurface extends StatelessWidget {
  const AppSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.translucent = false,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool translucent;
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: translucent
          ? AppColors.weatherBackdrop.withValues(alpha: .55)
          : kIsWeb
          ? FluidColors.surface
          : AppColors.surface,
      border: Border.all(
        color: translucent
            ? Colors.white.withValues(alpha: .2)
            : kIsWeb
            ? FluidColors.border
            : AppColors.border,
      ),
      borderRadius: BorderRadius.circular(AppRadii.surface),
    ),
    child: child,
  );
}

class AppContentWidth extends StatelessWidget {
  const AppContentWidth({
    super.key,
    required this.child,
    this.webMaxWidth = 768,
  });
  final Widget child;
  final double webMaxWidth;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: kIsWeb ? webMaxWidth : 768),
      child: child,
    ),
  );
}

class AppResponsiveColumns extends StatelessWidget {
  const AppResponsiveColumns({
    super.key,
    required this.main,
    required this.aside,
    this.breakpoint = 740,
    this.mainFlex = 2,
    this.asideFlex = 1,
    this.gap = 20,
  });

  final Widget main, aside;
  final double breakpoint;
  final int mainFlex;
  final int asideFlex;
  final double gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final split =
          kIsWeb &&
          constraints.maxWidth >= breakpoint &&
          MediaQuery.textScalerOf(context).scale(16) <= 24;
      return split
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: mainFlex, child: main),
                SizedBox(width: gap),
                Expanded(flex: asideFlex, child: aside),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [main, const SizedBox(height: 16), aside],
            );
    },
  );
}

extension ScrollContentPadding on EdgeInsets {
  // Scaffold.extendBody exposes the floating bar's footprint as bottom padding.
  EdgeInsets withBottomInsetOf(BuildContext context) =>
      copyWith(bottom: bottom + MediaQuery.paddingOf(context).bottom);
}

class SliverBottomInset extends StatelessWidget {
  const SliverBottomInset({super.key, this.spacing = 0});

  final double spacing;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
    child: SizedBox(height: spacing + MediaQuery.paddingOf(context).bottom),
  );
}
