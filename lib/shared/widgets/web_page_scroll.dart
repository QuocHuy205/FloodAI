import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/fluid_web_theme.dart';

/// One primary position per Web tab. Explicit controllers and horizontal
/// scrollers (including the hourly forecast) keep their usual behaviour.
class WebPageScroll extends StatefulWidget {
  const WebPageScroll({super.key, required this.child});

  final Widget child;

  @override
  State<WebPageScroll> createState() => _WebPageScrollState();
}

class _WebPageScrollState extends State<WebPageScroll> {
  final _controller = _WheelController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _controller.reduced = FluidLayout.reducedMotion(context);
    return PrimaryScrollController(
      controller: _controller,
      automaticallyInheritForPlatforms: TargetPlatform.values.toSet(),
      child: widget.child,
    );
  }
}

class _WheelController extends ScrollController {
  bool reduced = false;

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _WheelPosition(
    physics: physics,
    context: context,
    oldPosition: oldPosition,
    controller: this,
  );
}

class _WheelPosition extends ScrollPositionWithSingleContext {
  _WheelPosition({
    required super.physics,
    required super.context,
    required super.oldPosition,
    required this.controller,
  });

  final _WheelController controller;
  double? _target;

  @override
  void beginActivity(ScrollActivity? newActivity) {
    // Also discard a pending wheel target on drag, keyboard scroll or jump.
    _target = null;
    super.beginActivity(newActivity);
  }

  @override
  void pointerScroll(double delta) {
    // Flutter Web reports both trackpad and wheel as pointer scroll signals.
    // Pass through fine-grained deltas, including inertia cancellation.
    if (controller.reduced || delta.abs() < 60 || delta % 1 != 0) {
      super.pointerScroll(delta);
      return;
    }
    final pending = _target ?? pixels;
    final origin = (pending - pixels) * delta > 0 ? pending : pixels;
    final next = (origin + delta).clamp(minScrollExtent, maxScrollExtent);
    if (next == _target) return;
    unawaited(
      animateTo(
        next,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutCubic,
      ),
    );
    if (activity is DrivenScrollActivity) _target = next;
  }
}
