import 'package:flutter/material.dart';

import '../../core/theme/mobile_theme.dart';

Future<T?> showMobileSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool dismissible = true,
}) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: true,
  useSafeArea: true,
  isScrollControlled: true,
  showDragHandle: true,
  isDismissible: dismissible,
  enableDrag: dismissible,
  sheetAnimationStyle: MobileMotion.reduced(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          duration: MobileMotion.sheet,
          reverseDuration: MobileMotion.tab,
        ),
  builder: (context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(top: false, child: builder(context)),
  ),
);

class MobileSheetContent extends StatelessWidget {
  const MobileSheetContent({
    super.key,
    required this.title,
    required this.content,
    this.actions = const [],
  });

  final Widget title, content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(
        MobileSpec.margin,
        0,
        MobileSpec.margin,
        16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            child: DefaultTextStyle.merge(
              style: MobileSpec.title,
              child: title,
            ),
          ),
          const SizedBox(height: 14),
          content,
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 12),
            OverflowBar(
              spacing: 8,
              overflowSpacing: 8,
              alignment: MainAxisAlignment.end,
              children: actions,
            ),
          ],
        ],
      ),
    ),
  );
}
