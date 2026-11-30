import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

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
          : AppColors.surface,
      border: Border.all(
        color: translucent
            ? Colors.white.withValues(alpha: .2)
            : AppColors.border,
      ),
      borderRadius: BorderRadius.circular(AppRadii.surface),
    ),
    child: child,
  );
}

class AppContentWidth extends StatelessWidget {
  const AppContentWidth({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 768),
      child: child,
    ),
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
