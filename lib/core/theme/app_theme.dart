import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

abstract final class AppColors {
  static const primary = Color(0xFF0B5FA5),
      secondary = Color(0xFF0F766E),
      background = Color(0xFFFFFFFF),
      surface = background,
      surfaceSecondary = Color(0xFFFAFBFC),
      text = Color(0xFF12202E),
      secondaryText = Color(0xFF5D6B79),
      inactive = Color(0xFF657585),
      border = Color(0xFFE5ECF2),
      divider = Color(0xFFE9EEF3),
      navigationBorder = Color(0xFFDDE6EE),
      controlBorder = Color(0xFF828F9C),
      success = Color(0xFF15803D),
      attention = Color(0xFFB45309),
      error = Color(0xFFB91C1C),
      primaryContainer = Color(0xFFE6F2FB);

  // Contrast layers and actions composed over the existing weather imagery.
  static const weatherBackdrop = Color(0xFF142536);
  static const weatherAction = Color(0xFF0369A1);
}

abstract final class AppSystemUi {
  static const light = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
  );
}

abstract final class AppSpacing {
  static const xs = 4.0,
      sm = 8.0,
      md = 12.0,
      lg = 16.0,
      xl = 24.0,
      xxl = 32.0,
      xxxl = 48.0;
}

abstract final class AppRadii {
  static const control = 12.0, surface = 16.0;
}

abstract final class AppTypography {
  static const weatherTemperature = TextStyle(
    fontSize: 32,
    height: 40 / 32,
    fontWeight: FontWeight.w600,
    letterSpacing: -.5,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const heading = TextStyle(
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w600,
  );
  static const title = TextStyle(
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w600,
  );
  static const body = TextStyle(fontSize: 16, height: 24 / 16);
  static const secondary = TextStyle(fontSize: 14, height: 20 / 14);
  static const label = TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
  );
}

ThemeData buildTheme() => ThemeData(
  useMaterial3: true,
  iconTheme: const IconThemeData(
    fill: 0,
    weight: 400,
    grade: 0,
    opticalSize: 24,
  ),
  fontFamily: 'BeVietnamPro',
  fontFamilyFallback: const ['Noto Sans', 'Roboto', 'Arial'],
  colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary).copyWith(
    primary: AppColors.primary,
    onPrimary: AppColors.surface,
    primaryContainer: AppColors.primaryContainer,
    onPrimaryContainer: AppColors.primary,
    secondary: AppColors.secondary,
    secondaryContainer: AppColors.primaryContainer,
    onSecondaryContainer: AppColors.primary,
    surface: AppColors.surface,
    surfaceTint: Colors.transparent,
    surfaceBright: AppColors.surface,
    surfaceDim: AppColors.surfaceSecondary,
    surfaceContainerLowest: AppColors.surface,
    surfaceContainerLow: AppColors.surface,
    surfaceContainer: AppColors.surfaceSecondary,
    surfaceContainerHigh: AppColors.surfaceSecondary,
    surfaceContainerHighest: AppColors.surfaceSecondary,
    error: AppColors.error,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.secondaryText,
    outline: AppColors.controlBorder,
    outlineVariant: AppColors.border,
  ),
  scaffoldBackgroundColor: AppColors.background,
  canvasColor: AppColors.surface,
  textTheme: const TextTheme(
    displayLarge: AppTypography.weatherTemperature,
    headlineLarge: TextStyle(
      fontSize: 28,
      height: 36 / 28,
      fontWeight: FontWeight.w700,
    ),
    headlineMedium: TextStyle(
      fontSize: 24,
      height: 32 / 24,
      fontWeight: FontWeight.w700,
    ),
    headlineSmall: AppTypography.heading,
    titleLarge: AppTypography.heading,
    titleMedium: AppTypography.title,
    bodyLarge: AppTypography.body,
    bodyMedium: AppTypography.body,
    bodySmall: AppTypography.secondary,
    labelLarge: AppTypography.label,
    labelMedium: AppTypography.label,
    labelSmall: TextStyle(
      fontSize: 12,
      height: 16 / 12,
      fontWeight: FontWeight.w600,
    ),
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: AppColors.surface,
    surfaceTintColor: Colors.transparent,
    foregroundColor: AppColors.text,
    elevation: 0,
    scrolledUnderElevation: 0,
    titleTextStyle: TextStyle(
      fontFamily: 'BeVietnamPro',
      color: AppColors.text,
      fontSize: 22,
      height: 28 / 22,
      fontWeight: FontWeight.w600,
    ),
    systemOverlayStyle: AppSystemUi.light,
  ),
  dividerTheme: const DividerThemeData(
    color: AppColors.divider,
    thickness: 1,
    space: 1,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: AppColors.surface,
    hintStyle: const TextStyle(color: AppColors.secondaryText),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.control),
      borderSide: const BorderSide(color: AppColors.controlBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.control),
      borderSide: const BorderSide(color: AppColors.controlBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.control),
      borderSide: const BorderSide(color: AppColors.primary, width: 2),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(48, 48),
      textStyle: AppTypography.label,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
      ),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      backgroundColor: AppColors.surface,
      minimumSize: const Size(48, 48),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
      ),
    ),
  ),
  iconButtonTheme: IconButtonThemeData(
    style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
  ),
  cardTheme: CardThemeData(
    elevation: 0,
    margin: EdgeInsets.zero,
    color: AppColors.surface,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: AppColors.border),
      borderRadius: BorderRadius.circular(AppRadii.surface),
    ),
  ),
  chipTheme: ChipThemeData(
    backgroundColor: AppColors.surface,
    selectedColor: AppColors.primaryContainer,
    checkmarkColor: AppColors.primary,
    labelStyle: AppTypography.label.copyWith(
      color: WidgetStateColor.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return AppColors.inactive;
        }
        return states.contains(WidgetState.selected)
            ? AppColors.primary
            : AppColors.secondaryText;
      }),
    ),
    side: WidgetStateBorderSide.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? const BorderSide(color: AppColors.primaryContainer)
          : const BorderSide(color: AppColors.border),
    ),
  ),
  dialogTheme: const DialogThemeData(
    backgroundColor: AppColors.surface,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppSpacing.xl)),
    ),
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: AppColors.surface,
    modalBackgroundColor: AppColors.surface,
    surfaceTintColor: Colors.transparent,
    dragHandleColor: AppColors.inactive,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppSpacing.xl)),
    ),
  ),
  navigationBarTheme: const NavigationBarThemeData(
    backgroundColor: AppColors.surface,
    surfaceTintColor: Colors.transparent,
    indicatorColor: AppColors.primaryContainer,
  ),
);
