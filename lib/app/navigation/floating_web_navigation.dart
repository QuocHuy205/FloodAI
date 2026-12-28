import 'dart:ui' show ImageFilter, SemanticsRole;
import 'package:flutter/material.dart';
import '../../core/theme/fluid_web_theme.dart';
import '../../shared/widgets/app_bottom_navigation.dart';

class FloodWebMark extends StatelessWidget {
  const FloodWebMark({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          border: Border.all(color: context.line),
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [context.sky.primary.withValues(alpha: .26), context.mist],
          ),
        ),
        child: Icon(Icons.waves_rounded, color: context.sky.primary, size: 22),
      ),
      if (!compact) ...[
        const SizedBox(width: 10),
        Text.rich(
          TextSpan(
            text: 'Flood',
            children: [
              TextSpan(
                text: 'AI',
                style: TextStyle(color: context.sky.primary),
              ),
            ],
          ),
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            letterSpacing: -.75,
            fontSize: 21,
          ),
        ),
      ],
    ],
  );
}

class FloatingWebNavigation extends StatefulWidget {
  const FloatingWebNavigation({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    this.raised = false,
    this.onLogin,
    this.accountName,
  });
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool raised;
  final VoidCallback? onLogin;
  final String? accountName;
  @override
  State<FloatingWebNavigation> createState() => _NavState();
}

class _NavState extends State<FloatingWebNavigation> {
  final hover = ValueNotifier<Offset?>(null);
  @override
  void dispose() {
    hover.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final small = w < 720 || MediaQuery.textScalerOf(context).scale(14) > 18;
    final compact = w < 940 || MediaQuery.textScalerOf(context).scale(14) > 15;
    final reduced = FluidLayout.reducedMotion(context);
    final raised = widget.raised;
    final scheme = context.sky;
    final mark = InkWell(
      onTap: () => widget.onSelected(0),
      borderRadius: BorderRadius.circular(18),
      child: Semantics(
        label: 'FloodAI',
        button: true,
        excludeSemantics: true,
        child: FloodWebMark(compact: compact && !small),
      ),
    );
    final account = widget.accountName;
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.outlined(
          tooltip: context.night ? 'Chế độ sáng' : 'Chế độ tối',
          onPressed: () =>
              webTheme.value = context.night ? ThemeMode.light : ThemeMode.dark,
          style: IconButton.styleFrom(
            side: BorderSide(color: context.line),
            foregroundColor: scheme.onSurface,
          ),
          icon: Icon(
            context.night
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined,
            size: 20,
          ),
        ),
        const SizedBox(width: 6),
        if (account == null && !compact && widget.onLogin != null)
          OutlinedButton(
            onPressed: widget.onLogin,
            child: const Text('Đăng nhập'),
          )
        else
          IconButton.outlined(
            tooltip:
                account ?? (widget.onLogin == null ? 'Cá nhân' : 'Đăng nhập'),
            onPressed: account == null && widget.onLogin != null
                ? widget.onLogin
                : () => widget.onSelected(4),
            style: IconButton.styleFrom(
              side: BorderSide(color: context.line),
              foregroundColor: scheme.onSurface,
            ),
            icon: account != null && account.isNotEmpty
                ? Text(account.characters.first.toUpperCase())
                : const Icon(Icons.person_outline_rounded, size: 20),
          ),
      ],
    );
    final row = Semantics(
      role: SemanticsRole.navigation,
      child: LayoutBuilder(
        builder: (context, b) {
          final item = b.maxWidth / 5;
          return SizedBox(
            height: 44,
            child: Stack(
              children: [
                if (widget.selectedIndex >= 0)
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: item,
                    child: AnimatedSlide(
                      duration: reduced
                          ? Duration.zero
                          : const Duration(milliseconds: 230),
                      curve: Curves.easeOutCubic,
                      offset: Offset(widget.selectedIndex.toDouble(), 0),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1),
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(32),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: .46),
                              ),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.white.withValues(
                                    alpha: context.night ? .31 : .82,
                                  ),
                                  Colors.white.withValues(
                                    alpha: context.night ? .1 : .38,
                                  ),
                                ],
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x1803192e),
                                  offset: Offset(0, 3),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                Row(
                  children: [
                    for (var i = 0; i < 5; i++)
                      Expanded(
                        child: _LiquidTab(
                          index: i,
                          selected: widget.selectedIndex == i,
                          icons: item < 88,
                          onTap: () => widget.onSelected(i),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
    return Center(
      child: Container(
        key: const ValueKey('fluid-web-navigation'),
        width: (w * (small ? .95 : .92)).clamp(0, 1390),
        margin: EdgeInsets.only(top: small ? 8 : 16, bottom: 4),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(small ? 27 : 40),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 9, sigmaY: 9),
            child: MouseRegion(
              onHover: reduced ? null : (e) => hover.value = e.localPosition,
              onExit: (_) => hover.value = null,
              child: AnimatedContainer(
                duration: reduced ? Duration.zero : FluidLayout.controlMotion,
                decoration: BoxDecoration(
                  color: raised
                      ? scheme.surface.withValues(alpha: .94)
                      : Colors.white.withValues(alpha: .09),
                  borderRadius: BorderRadius.circular(small ? 27 : 40),
                  border: Border.all(
                    color: Colors.white.withValues(
                      alpha: context.night ? .36 : .68,
                    ),
                  ),
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: ValueListenableBuilder<Offset?>(
                            valueListenable: hover,
                            builder: (_, p, _) => p == null
                                ? const SizedBox()
                                : CustomPaint(
                                    painter: _Reflection(p, scheme.primary),
                                  ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: small ? 8 : 16,
                          vertical: small ? 6 : 10,
                        ),
                        child: small
                            ? Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [mark, actions],
                                  ),
                                  row,
                                ],
                              )
                            : Stack(
                                alignment: Alignment.center,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [mark, actions],
                                  ),
                                  SizedBox(
                                    width: compact
                                        ? (w * .92 - 250).clamp(200, 500)
                                        : 520,
                                    child: row,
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
    );
  }
}

class _Reflection extends CustomPainter {
  const _Reflection(this.point, this.color);
  final Offset point;
  final Color color;
  @override
  void paint(Canvas c, Size size) {
    final box = Rect.fromCircle(center: point, radius: 100);
    c.drawRect(
      box,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: .17), color.withValues(alpha: 0)],
        ).createShader(box),
    );
  }

  @override
  bool shouldRepaint(_Reflection old) =>
      old.point != point || old.color != color;
}

class _LiquidTab extends StatefulWidget {
  const _LiquidTab({
    required this.index,
    required this.selected,
    required this.icons,
    required this.onTap,
  });
  final int index;
  final bool selected, icons;
  final VoidCallback onTap;
  @override
  State<_LiquidTab> createState() => _LiquidTabState();
}

class _LiquidTabState extends State<_LiquidTab> {
  bool hover = false, pressed = false;
  @override
  Widget build(BuildContext context) {
    final name = AppBottomNavigation.destinations[widget.index].$2;
    final d = FluidLayout.reducedMotion(context)
        ? Duration.zero
        : FluidLayout.controlMotion;
    return Semantics(
      selected: widget.selected,
      button: true,
      label: name,
      child: Tooltip(
        message: widget.icons ? name : '',
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: widget.onTap,
          onHover: (v) => setState(() => hover = v),
          onHighlightChanged: (v) => setState(() => pressed = v),
          child: ExcludeSemantics(
            child: AnimatedSlide(
              duration: d,
              offset: hover ? const Offset(0, -.035) : Offset.zero,
              child: AnimatedScale(
                duration: d,
                scale: pressed ? .955 : 1,
                child: Center(
                  child: widget.icons
                      ? Icon(
                          const [
                            Icons.wb_cloudy_outlined,
                            Icons.bookmark_border,
                            Icons.forum_outlined,
                            Icons.waves_rounded,
                            Icons.person_outline,
                          ][widget.index],
                          size: 21,
                        )
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            name,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: widget.selected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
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
