import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/fluid_web_theme.dart';

ButtonStyle fluidTonalButtonStyle() => FilledButton.styleFrom(
  backgroundColor: FluidColors.soft,
  foregroundColor: FluidColors.active,
);

class FluidContent extends StatelessWidget {
  const FluidContent({
    super.key,
    required this.child,
    this.maxWidth = FluidLayout.maxWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: FluidLayout.gutter(MediaQuery.sizeOf(context).width),
        ),
        child: child,
      ),
    ),
  );
}

class FluidPageHeader extends StatelessWidget {
  const FluidPageHeader({
    super.key,
    required this.title,
    this.caption,
    this.actions = const [],
  });

  final String title;
  final String? caption;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide =
          constraints.maxWidth >= 690 &&
          MediaQuery.textScalerOf(context).scale(16) <= 22;
      final titleBlock = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: TextStyle(
                color: FluidColors.text,
                fontSize: constraints.maxWidth >= 540 ? 34 : 29,
                height: 1.18,
                fontWeight: FontWeight.w700,
                letterSpacing: -.95,
              ),
            ),
          ),
          if (caption != null) ...[
            const SizedBox(height: 8),
            Text(
              caption!,
              style: const TextStyle(
                color: FluidColors.secondary,
                fontSize: 14,
                height: 1.55,
              ),
            ),
          ],
        ],
      );
      if (actions.isEmpty) return titleBlock;
      final controls = Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: actions,
      );
      return wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: titleBlock),
                const SizedBox(width: 24),
                Flexible(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: controls,
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [titleBlock, const SizedBox(height: 16), controls],
            );
    },
  );
}

class FluidSurface extends StatelessWidget {
  const FluidSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
  });

  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: FluidColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: FluidColors.border),
    ),
    child: Material(
      type: MaterialType.transparency,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class FluidFooter extends StatelessWidget {
  const FluidFooter({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(top: 32, bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(height: 1),
        SizedBox(height: 14),
        Text(
          'FloodAI · Thời tiết & thủy văn',
          style: TextStyle(fontSize: 12, color: FluidColors.secondary),
        ),
      ],
    ),
  );
}

class FluidFeatureIcon extends StatelessWidget {
  const FluidFeatureIcon(this.icon, {super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: FluidColors.soft,
      borderRadius: BorderRadius.circular(22),
    ),
    child: SizedBox.square(
      dimension: 76,
      child: Icon(icon, size: 32, color: FluidColors.primary),
    ),
  );
}

class FluidSectionTitle extends StatelessWidget {
  const FluidSectionTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      title,
      style: const TextStyle(
        fontSize: 21,
        fontWeight: FontWeight.w700,
        letterSpacing: -.35,
        color: FluidColors.text,
      ),
    ),
  );
}

Future<T?> showFluidDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  bool useRootNavigator = true,
}) => showDialog<T>(
  context: context,
  builder: (dialogContext) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.escape): () =>
          Navigator.of(dialogContext).maybePop<T>(),
    },
    child: builder(dialogContext),
  ),
  requestFocus: true,
  useRootNavigator: useRootNavigator,
  barrierDismissible: barrierDismissible,
  barrierColor: const Color(0x45142B3A),
  animationStyle: FluidLayout.reducedMotion(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          duration: Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeIn,
        ),
);
