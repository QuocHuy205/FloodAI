import 'package:flutter/material.dart';

import '../../core/theme/fluid_web_theme.dart';
import 'fluid_web.dart';

class FluidPickerButton extends StatelessWidget {
  const FluidPickerButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.caption,
  });

  final String label;
  final String? caption;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style:
        OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          visualDensity: VisualDensity.standard,
          backgroundColor: context.glass,
          foregroundColor: context.sky.onSurface,
          padding: const EdgeInsets.fromLTRB(9, 7, 12, 7),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ).copyWith(
          side: WidgetStateProperty.resolveWith(
            (states) => _controlSide(context, states),
          ),
        ),
    child: Row(
      mainAxisSize: caption == null ? MainAxisSize.min : MainAxisSize.max,
      children: [
        _ControlIcon(icon),
        const SizedBox(width: 10),
        Flexible(
          fit: caption == null ? FlexFit.loose : FlexFit.tight,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (caption != null)
                Text(
                  caption!,
                  style: TextStyle(
                    color: context.sky.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Icon(Icons.expand_more_rounded, size: 19, color: context.sky.primary),
      ],
    ),
  );
}

class FluidIconAction extends StatelessWidget {
  const FluidIconAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton.outlined(
    tooltip: label,
    onPressed: onPressed,
    icon: Icon(icon, size: 20),
    style: fluidIconActionStyle(context),
  );
}

ButtonStyle fluidIconActionStyle(BuildContext context) =>
    IconButton.styleFrom(
      minimumSize: const Size.square(46),
      foregroundColor: context.sky.primary,
      backgroundColor: context.sky.primaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
    ).copyWith(
      side: WidgetStateProperty.resolveWith(
        (states) => _controlSide(context, states),
      ),
    );

class FluidDialogHeading extends StatelessWidget {
  const FluidDialogHeading({
    super.key,
    required this.title,
    required this.icon,
  });
  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      _ControlIcon(icon, size: 38),
      const SizedBox(width: 12),
      Flexible(child: FluidSectionTitle(title)),
    ],
  );
}

BorderSide _controlSide(BuildContext context, Set<WidgetState> states) =>
    states.contains(WidgetState.focused)
    ? BorderSide(color: context.sky.primary, width: 2)
    : BorderSide(color: context.line);

class _ControlIcon extends StatelessWidget {
  const _ControlIcon(this.icon, {this.size = 32});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: context.sky.primaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 18, color: context.sky.primary),
    ),
  );
}

class FluidChoiceChip extends StatelessWidget {
  const FluidChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Text(label),
    selected: selected,
    onSelected: onSelected,
    showCheckmark: true,
    shape: const StadiumBorder(),
    color: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return context.sky.primaryContainer;
      }
      if (states.contains(WidgetState.hovered)) return context.mist;
      return context.glass;
    }),
    side: BorderSide(color: selected ? Colors.transparent : context.line),
    labelStyle: TextStyle(
      color: selected ? context.sky.primary : context.sky.onSurfaceVariant,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
    ),
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
  );
}

Future<T?> showFluidChoices<T>({
  required BuildContext context,
  required String title,
  required IconData icon,
  required List<T> options,
  required String Function(T) label,
  required bool Function(T) isSelected,
}) => showFluidDialog<T>(
  context: context,
  builder: (context) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
    // Dialog.constraints only exists in newer Flutter; ConstrainedBox keeps 3.32.5 compiling.
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: FluidDialogHeading(title: title, icon: icon),
                ),
                FluidIconAction(
                  label: 'Đóng',
                  icon: Icons.close_rounded,
                  onPressed: () => Navigator.of(context).pop<T>(),
                ),
              ],
            ),
            const SizedBox(height: 15),
            if (options.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('Chưa có lựa chọn phù hợp.'),
              )
            else
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (index, option) in options.indexed) ...[
                        if (index > 0) const SizedBox(height: 4),
                        _ChoiceRow(
                          label: label(option),
                          selected: isSelected(option),
                          autofocus:
                              isSelected(option) ||
                              (index == 0 && !options.any(isSelected)),
                          onPressed: () => Navigator.of(context).pop<T>(option),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  ),
);

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    required this.label,
    required this.selected,
    required this.autofocus,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final bool autofocus;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: OutlinedButton(
      autofocus: autofocus,
      onPressed: onPressed,
      style:
          OutlinedButton.styleFrom(
            minimumSize: const Size(0, 46),
            alignment: Alignment.centerLeft,
            visualDensity: VisualDensity.standard,
            backgroundColor: selected
                ? context.sky.primaryContainer
                : context.glass,
            foregroundColor: selected
                ? context.sky.primary
                : context.sky.onSurface,
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          ).copyWith(
            side: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused)
                  ? _controlSide(context, states)
                  : const BorderSide(color: Colors.transparent),
            ),
          ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          if (selected)
            const Icon(Icons.check_circle_outline_rounded, size: 20),
        ],
      ),
    ),
  );
}
