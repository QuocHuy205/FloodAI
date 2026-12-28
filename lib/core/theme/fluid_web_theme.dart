import 'package:flutter/material.dart';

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
  static const maxWidth = 1334.0;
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

// Kept above the Router so theme changes preserve all five navigator stacks.
final webTheme = ValueNotifier(ThemeMode.dark);
final webMotion = ValueNotifier(true);

extension AtmosphericContext on BuildContext {
  ColorScheme get sky => Theme.of(this).colorScheme;
  bool get night => sky.brightness == Brightness.dark;
  Color get glass => sky.surface.withValues(alpha: night ? .82 : .78);
  Color get line => sky.onSurface.withValues(alpha: night ? .16 : .15);
  Color get mist => sky.onSurface.withValues(alpha: .075);
}

ThemeData buildFluidWebTheme({bool dark = false}) {
  final ink = dark ? const Color(0xfff4fbff) : const Color(0xff0a3044);
  final muted = dark ? const Color(0xffc1d7e2) : const Color(0xff385b70);
  final accent = dark ? const Color(0xffa5ecf2) : const Color(0xff006278);
  final panel = dark ? const Color(0xff102b3b) : const Color(0xfff5fcff);
  final soft = dark ? const Color(0xff22495a) : const Color(0xffd3eff6);
  final border = ink.withValues(alpha: .18);
  final scheme =
      ColorScheme.fromSeed(
        seedColor: accent,
        brightness: dark ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: accent,
        onPrimary: dark ? const Color(0xff072737) : Colors.white,
        primaryContainer: soft,
        onPrimaryContainer: accent,
        secondaryContainer: soft,
        onSecondaryContainer: ink,
        surface: panel,
        surfaceTint: Colors.transparent,
        surfaceContainer: soft,
        surfaceContainerHighest: soft,
        onSurface: ink,
        onSurfaceVariant: muted,
        outline: muted,
        outlineVariant: border,
      );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'Inter',
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(20));
  OutlineInputBorder field(Color c) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(15),
    borderSide: BorderSide(color: c),
  );
  return base.copyWith(
    scaffoldBackgroundColor: panel,
    canvasColor: panel,
    textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
    hoverColor: accent.withValues(alpha: .1),
    focusColor: accent.withValues(alpha: .21),
    iconTheme: IconThemeData(color: ink),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: accent,
      selectionColor: accent.withValues(alpha: .25),
      selectionHandleColor: accent,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: panel,
      foregroundColor: ink,
      scrolledUnderElevation: 0,
    ),
    dividerTheme: DividerThemeData(color: border, thickness: 1),
    cardTheme: CardThemeData(
      color: panel,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: shape,
    ),
    popupMenuTheme: PopupMenuThemeData(color: panel, shape: shape),
    scrollbarTheme: ScrollbarThemeData(
      radius: const Radius.circular(9),
      thickness: const WidgetStatePropertyAll(6),
      thumbColor: WidgetStatePropertyAll(muted.withValues(alpha: .55)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: scheme.onPrimary,
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 13),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        backgroundColor: ink.withValues(alpha: .065),
        side: BorderSide(color: border),
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: panel.withValues(alpha: .64),
      hintStyle: TextStyle(color: muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 17, vertical: 17),
      prefixIconColor: muted,
      suffixIconColor: muted,
      border: field(border),
      enabledBorder: field(border),
      focusedBorder: field(accent),
      errorBorder: field(scheme.error),
    ),
    chipTheme: base.chipTheme.copyWith(
      selectedColor: soft,
      checkmarkColor: accent,
      side: BorderSide(color: border),
      shape: const StadiumBorder(),
    ),
    dialogTheme: DialogThemeData(backgroundColor: panel, shape: shape),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: panel),
  );
}
