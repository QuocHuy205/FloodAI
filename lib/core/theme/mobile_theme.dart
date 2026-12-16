import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app_theme.dart';

bool get isFloodMobile =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

abstract final class MobileColors {
  static const background = Color(0xFFF5F7FA);
  static const surface = Colors.white;
  static const primary = Color(0xFF006B96);
  static const pressed = Color(0xFF00577C);
  static const soft = Color(0xFFE3F1F8);
  static const ink = Color(0xFF142630);
  static const secondary = Color(0xFF536478);
  static const border = Color(0xFFE2E8EE);
  static const hydrology = Color(0xFF168497);
  static const warning = Color(0xFF94631C);
  static const error = Color(0xFFB93842);
}

abstract final class MobileMotion {
  static const control = Duration(milliseconds: 100);
  static const tab = Duration(milliseconds: 180);
  static const indicator = Duration(milliseconds: 240);
  static const route = Duration(milliseconds: 240);
  static const sheet = Duration(milliseconds: 260);
  static const ease = Cubic(.2, 0, 0, 1);
  static const weather = Duration(milliseconds: 620);

  static bool reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ||
      View.of(context).platformDispatcher.accessibilityFeatures.reduceMotion;
}

abstract final class MobileSpec {
  static const margin = 20.0;
  static const fieldRadius = 12.0;
  static const tileRadius = 16.0;
  static const secondarySurface = Color(0xFFF5F7F9);
  static const selectedSurface = Color(0xFFE5F1F7);
  static const selectedText = Color(0xFF004B6B);
  static const ink = Color(0xFF14232D);
  static const muted = Color(0xFF64748B);
  static const divider = Color(0xFFE5E9ED);
  static const watch = Color(0xFFC27803);
  static const controlShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(fieldRadius)),
  );
  static const headline = TextStyle(
    fontFamily: 'Inter',
    fontSize: 26,
    height: 32 / 26,
    letterSpacing: -.4,
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation.weight(700)],
    color: ink,
  );
  static const title = TextStyle(
    fontFamily: 'Inter',
    fontSize: 17,
    height: 22 / 17,
    letterSpacing: -.2,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation.weight(600)],
    color: ink,
  );
  static const body = TextStyle(
    fontFamily: 'Inter',
    fontSize: 15,
    height: 22 / 15,
    color: ink,
  );
  static const label = TextStyle(
    fontFamily: 'Inter',
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation.weight(600)],
  );
  static const metadata = TextStyle(
    fontFamily: 'Inter',
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: .1,
    color: muted,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

ThemeData buildModernMobileTheme() {
  final base = buildMobileTheme();
  const field = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(MobileSpec.fieldRadius)),
    borderSide: BorderSide(color: MobileSpec.divider),
  );
  final t = base.textTheme.apply(
    fontFamily: 'Inter',
    bodyColor: MobileSpec.ink,
    displayColor: MobileSpec.ink,
  );
  return base.copyWith(
    scaffoldBackgroundColor: Colors.white,
    dividerColor: MobileSpec.divider,
    colorScheme: base.colorScheme.copyWith(
      primaryContainer: MobileSpec.selectedSurface,
      onPrimaryContainer: MobileSpec.selectedText,
      surfaceContainerLow: MobileSpec.secondarySurface,
      surfaceContainer: MobileSpec.secondarySurface,
      onSurface: MobileSpec.ink,
      onSurfaceVariant: MobileSpec.muted,
      outlineVariant: MobileSpec.divider,
    ),
    textTheme: t.copyWith(
      headlineSmall: MobileSpec.headline,
      headlineMedium: MobileSpec.headline,
      titleLarge: MobileSpec.title,
      titleMedium: MobileSpec.title,
      bodyMedium: MobileSpec.body,
      bodyLarge: MobileSpec.body,
      bodySmall: MobileSpec.metadata,
      labelSmall: MobileSpec.metadata,
      labelMedium: MobileSpec.label,
      labelLarge: MobileSpec.label,
    ),
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      foregroundColor: MobileSpec.ink,
      titleTextStyle: MobileSpec.title,
    ),
    dividerTheme: const DividerThemeData(
      color: MobileSpec.divider,
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      fillColor: MobileSpec.secondarySurface,
      border: field,
      enabledBorder: field,
      disabledBorder: field,
      focusedBorder: field.copyWith(
        borderSide: const BorderSide(color: MobileColors.primary, width: 1.5),
      ),
      errorBorder: field.copyWith(
        borderSide: const BorderSide(color: MobileColors.error),
      ),
      focusedErrorBorder: field.copyWith(
        borderSide: const BorderSide(color: MobileColors.error, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: base.filledButtonTheme.style?.copyWith(
        shape: const WidgetStatePropertyAll(MobileSpec.controlShape),
        textStyle: const WidgetStatePropertyAll(MobileSpec.label),
        animationDuration: MobileMotion.control,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: base.outlinedButtonTheme.style?.copyWith(
        shape: const WidgetStatePropertyAll(MobileSpec.controlShape),
        textStyle: const WidgetStatePropertyAll(MobileSpec.label),
        animationDuration: MobileMotion.control,
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: MobileSpec.secondarySurface,
      selectedColor: MobileSpec.selectedSurface,
      shape: MobileSpec.controlShape,
    ),
    bottomSheetTheme: base.bottomSheetTheme.copyWith(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    ),
    dialogTheme: base.dialogTheme.copyWith(shape: MobileSpec.controlShape),
  );
}

ThemeData buildMobileTheme() {
  final base = buildTheme();
  const fieldShape = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(13)),
    borderSide: BorderSide.none,
  );
  return base.copyWith(
    scaffoldBackgroundColor: MobileColors.background,
    canvasColor: MobileColors.surface,
    dividerColor: MobileColors.border,
    colorScheme: base.colorScheme.copyWith(
      primary: MobileColors.primary,
      onPrimary: Colors.white,
      primaryContainer: MobileColors.soft,
      onPrimaryContainer: MobileColors.pressed,
      secondary: MobileColors.hydrology,
      secondaryContainer: MobileColors.soft,
      onSecondaryContainer: MobileColors.pressed,
      surface: MobileColors.surface,
      surfaceContainerLowest: MobileColors.surface,
      surfaceContainerLow: MobileColors.background,
      surfaceContainer: MobileColors.background,
      onSurface: MobileColors.ink,
      onSurfaceVariant: MobileColors.secondary,
      outlineVariant: MobileColors.border,
      error: MobileColors.error,
    ),
    textTheme: base.textTheme.apply(
      bodyColor: MobileColors.ink,
      displayColor: MobileColors.ink,
    ),
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: MobileColors.background,
      foregroundColor: MobileColors.ink,
      scrolledUnderElevation: 0,
      titleTextStyle: base.textTheme.titleLarge?.copyWith(
        color: MobileColors.ink,
        fontWeight: FontWeight.w700,
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: MobileColors.border,
      thickness: .7,
    ),
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      filled: true,
      fillColor: const Color(0xFFEEF3F7),
      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 15),
      prefixIconColor: MobileColors.secondary,
      suffixIconColor: MobileColors.secondary,
      enabledBorder: fieldShape,
      border: fieldShape,
      disabledBorder: fieldShape,
      focusedBorder: fieldShape.copyWith(
        borderSide: const BorderSide(color: MobileColors.primary, width: 1.5),
      ),
      errorBorder: fieldShape.copyWith(
        borderSide: const BorderSide(color: MobileColors.error),
      ),
      focusedErrorBorder: fieldShape.copyWith(
        borderSide: const BorderSide(color: MobileColors.error, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 13),
        backgroundColor: MobileColors.primary,
        foregroundColor: Colors.white,
        shape: const StadiumBorder(),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: const StadiumBorder(),
        side: const BorderSide(color: MobileColors.border),
        foregroundColor: MobileColors.pressed,
        backgroundColor: MobileColors.surface,
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: MobileColors.background,
      selectedColor: MobileColors.soft,
      side: BorderSide.none,
      shape: const StadiumBorder(),
    ),
    dialogTheme: base.dialogTheme.copyWith(
      backgroundColor: MobileColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    bottomSheetTheme: base.bottomSheetTheme.copyWith(
      backgroundColor: MobileColors.surface,
      modalBackgroundColor: MobileColors.surface,
      modalBarrierColor: const Color(0x55142630),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    popupMenuTheme: base.popupMenuTheme.copyWith(
      color: MobileColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}
