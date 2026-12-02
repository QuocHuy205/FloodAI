import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

class AppHorizontalScroll extends StatefulWidget {
  const AppHorizontalScroll({super.key, this.scrollKey, required this.child});

  final Key? scrollKey;
  final Widget child;

  @override
  State<AppHorizontalScroll> createState() => _AppHorizontalScrollState();
}

class _AppHorizontalScrollState extends State<AppHorizontalScroll> {
  late final _controller = ScrollController();

  @override
  void dispose() {
    if (kIsWeb) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scroll = SingleChildScrollView(
      key: widget.scrollKey,
      controller: kIsWeb ? _controller : null,
      scrollDirection: Axis.horizontal,
      child: widget.child,
    );
    if (!kIsWeb) return scroll;
    final behavior = ScrollConfiguration.of(context);
    return ScrollConfiguration(
      behavior: behavior.copyWith(
        scrollbars: false,
        dragDevices: {...behavior.dragDevices, PointerDeviceKind.mouse},
      ),
      child: Scrollbar(controller: _controller, child: scroll),
    );
  }
}
