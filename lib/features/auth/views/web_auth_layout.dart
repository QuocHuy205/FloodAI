import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/fluid_web_theme.dart';
import '../../../shared/widgets/flood_brand_art.dart';

class WebAuthLayout extends StatelessWidget {
  const WebAuthLayout({super.key, required this.form});

  final Widget form;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, viewport) {
      final split =
          viewport.maxWidth >= 840 &&
          viewport.maxHeight >= 400 &&
          MediaQuery.textScalerOf(context).scale(16) <= 22;
      final routeAnimation = ModalRoute.of(context)?.animation;
      final child = ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 422),
        child: form,
      );
      final animatedForm = switch (routeAnimation) {
        final animation? when !FluidLayout.reducedMotion(context) =>
          _animateForm(animation, child),
        _ => child,
      };
      return ColoredBox(
        color: FluidColors.surface,
        child: split
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Expanded(flex: 48, child: _WeatherPanel()),
                  Expanded(
                    flex: 52,
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.all(32),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: math.max(580.0, viewport.maxHeight - 64),
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 580),
                            child: Align(
                              alignment: Alignment.topCenter,
                              heightFactor: 1,
                              child: animatedForm,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              )
            : SafeArea(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(
                        height: 132,
                        child: _WeatherPanel(compact: true),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                        child: Center(child: animatedForm),
                      ),
                    ],
                  ),
                ),
              ),
      );
    },
  );

  Widget _animateForm(Animation<double> animation, Widget child) {
    final eased = animation.drive(CurveTween(curve: Curves.easeOutCubic));
    return FadeTransition(
      opacity: eased.drive(Tween(begin: .68, end: 1.0)),
      child: SlideTransition(
        position: eased.drive(
          Tween(begin: const Offset(0, .012), end: Offset.zero),
        ),
        child: child,
      ),
    );
  }
}

class _WeatherPanel extends StatelessWidget {
  const _WeatherPanel({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final inset = compact ? 24.0 : 40.0;
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFF2E5775)),
        Image.asset(
          'assets/weather/cloudy.jpg',
          fit: BoxFit.cover,
          alignment: compact ? Alignment.topCenter : Alignment.center,
          excludeFromSemantics: true,
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xA0184262), Color(0x083386B5), Color(0xD51A344B)],
              stops: [0, .44, 1],
            ),
          ),
        ),
        Positioned(
          top: inset,
          left: inset,
          right: inset,
          child: const Row(
            children: [
              FloodBrandMark(size: 38),
              SizedBox(width: 11),
              Flexible(
                child: Text(
                  'FloodAI',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 22,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!compact)
          Positioned(
            left: inset,
            right: inset,
            bottom: inset,
            child: Align(
              alignment: Alignment.bottomLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: const Text(
                  'Dự báo thời tiết và lưu lượng sông theo khu vực.',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 27,
                    height: 1.2,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
