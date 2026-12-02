import 'package:flutter/material.dart';

import 'app_theme.dart';

abstract final class FluidColors {
  static const background = Color(0xFFF7F9FC);
  static const surface = Colors.white;
  static const primary = Color(0xFF0B5FA5);
  static const primaryHover = Color(0xFF084C84);
  static const soft = Color(0xFFE6F1FA);
  static const active = primary;
  static const text = Color(0xFF142B3A);
  static const secondary = Color(0xFF5D6D83);
  static const border = Color(0xFFDFE7EF);
  static const divider = Color(0xFFECF0F3);
  static const hover = Color(0xFFF0F5F8);
  static const icon = Color(0xFF5285A1);
  static const hydrology = Color(0xFF168497);
  static const success = Color(0xFF25805B);
  static const warning = Color(0xFFB7791F);
  static const error = Color(0xFFB93842);
}

abstract final class FluidLayout {
  static const navigationBreakpoint = 768.0;
  static const maxWidth = 1400.0;
  static const motion = Duration(milliseconds: 280);
  static const pageMotion = Duration(milliseconds: 240);
  static const controlMotion = Duration(milliseconds: 150);

  static bool wide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= navigationBreakpoint &&
      MediaQuery.textScalerOf(context).scale(16) <= 22;

  static bool reducedMotion(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ||
      View.of(context).platformDispatcher.accessibilityFeatures.reduceMotion;

  static double gutter(double width) => width >= 1024
      ? 32
      : width >= 768
      ? 24
      : 16;
}

ThemeData buildFluidWebTheme() {
  final base = buildTheme();
  return base.copyWith(
    scaffoldBackgroundColor: FluidColors.background,
    canvasColor: FluidColors.surface,
    hoverColor: FluidColors.hover,
    focusColor: FluidColors.soft,
    colorScheme: base.colorScheme.copyWith(
      primary: FluidColors.primary,
      primaryContainer: FluidColors.soft,
      onPrimaryContainer: FluidColors.active,
      surface: FluidColors.surface,
      surfaceContainer: FluidColors.background,
      onSurface: FluidColors.text,
      onSurfaceVariant: FluidColors.secondary,
      outlineVariant: FluidColors.border,
      error: FluidColors.error,
    ),
    textTheme: base.textTheme.apply(
      bodyColor: FluidColors.text,
      displayColor: FluidColors.text,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: FluidColors.primary,
      selectionColor: FluidColors.primary.withValues(alpha: .19),
      selectionHandleColor: FluidColors.primary,
    ),
    popupMenuTheme: base.popupMenuTheme.copyWith(
      color: FluidColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: FluidColors.border),
      ),
      elevation: 5,
    ),
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: FluidColors.background,
      foregroundColor: FluidColors.text,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
    ),
    dividerTheme: base.dividerTheme.copyWith(color: FluidColors.divider),
    filledButtonTheme: FilledButtonThemeData(
      style:
          FilledButton.styleFrom(
            minimumSize: const Size(44, 44),
            backgroundColor: FluidColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          ).copyWith(
            backgroundColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.disabled)
                  ? FluidColors.divider
                  : states.contains(WidgetState.hovered)
                  ? FluidColors.primaryHover
                  : FluidColors.primary,
            ),
          ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(44, 44),
        backgroundColor: FluidColors.surface,
        foregroundColor: FluidColors.active,
        side: const BorderSide(color: FluidColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      ),
    ),
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      fillColor: FluidColors.surface,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: FluidColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: FluidColors.primary, width: 1.5),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      selectedColor: FluidColors.soft,
      checkmarkColor: FluidColors.active,
      side: const BorderSide(color: FluidColors.border),
    ),
    dialogTheme: base.dialogTheme.copyWith(
      backgroundColor: FluidColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
  );
}
