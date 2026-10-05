import 'package:flutter/material.dart';

/// Racing editorial. Tokens: docs/design/GUIA-DISENO-F1.md.
/// Sporting colors and numbers belong to f1_visual_identity.dart.
class AppColors {
  AppColors._();
  static Brightness brightness = Brightness.dark;
  static bool get isLight => brightness == Brightness.light;
  static Color get background =>
      isLight ? const Color(0xFFDDE1E4) : const Color(0xFF0E1114);
  static Color get background2 => background;
  static Color get surface1 =>
      isLight ? const Color(0xFFFFFFFF) : const Color(0xFF1A1E22);
  static Color get surface2 => surface1;
  static Color get surface3 =>
      isLight ? const Color(0xFFE6E9EC) : const Color(0xFF2A3036);
  static Color get surface4 =>
      isLight ? const Color(0xFFD7DDE2) : const Color(0xFF353D45);
  static Color get textPrimary =>
      isLight ? const Color(0xFF12161A) : const Color(0xFFEEF0F2);
  static Color get textSecondary =>
      isLight ? const Color(0xFF5B636B) : const Color(0xFFAAB3BA);
  static Color get textTertiary => textSecondary;
  static Color get border1 =>
      isLight ? const Color(0xFFC6CBD0) : const Color(0xFF3B444D);
  static Color get border2 =>
      isLight ? const Color(0xFF858F98) : const Color(0xFF697680);
  static Color get primary =>
      isLight ? const Color(0xFFC82A20) : const Color(0xFFFF6358);
  static Color get onPrimary =>
      isLight ? Colors.white : const Color(0xFF12161A);
  static Color get ink => textPrimary;
  static Color get onInk => isLight ? Colors.white : const Color(0xFF12161A);
  static Color get info =>
      isLight ? const Color(0xFF00677A) : const Color(0xFF78D5E8);
  static Color get ok =>
      isLight ? const Color(0xFF00724F) : const Color(0xFF62D6A7);
  static Color get warning =>
      isLight ? const Color(0xFF865300) : const Color(0xFFFFCD70);
  static Color get error =>
      isLight ? const Color(0xFFB5243C) : const Color(0xFFFF8594);
  static Color get gold =>
      isLight ? const Color(0xFF806000) : const Color(0xFFEBC66F);
  static Color get silver =>
      isLight ? const Color(0xFF596675) : const Color(0xFFB9C5D0);
  static Color get bronze =>
      isLight ? const Color(0xFF97531B) : const Color(0xFFDCA375);
  // Compatibility aliases; new code uses semantic names.
  static Color get lime => primary;
  static Color get lime2 => primary;
  static Color get cyan => info;
  static Color get violet => info;
  static Color get magenta => primary;
  static Color get orange => warning;
  static Color get glassFill => surface1;
  static Color get glassStrong => surface3;
  static Color get glassBorder => border1;
  static Color get accentCyan => info;
  static Color get accentLime => primary;
  static Color get accentMagenta => primary;
  static Color get accentViolet => info;
  static Color get accentOrange => warning;
  static Color get backgroundDeep => background;
}

class AppRadii {
  AppRadii._();
  static const double xs = 2, sm = 4, md = 8, lg = 8, xl = 12;
}

class AppSpacing {
  AppSpacing._();
  static const double xs = 4, sm = 8, md = 16, lg = 24, xl = 32;
  static const screen = EdgeInsets.fromLTRB(16, 16, 16, 24);
}

/// Bundled fonts keep the first offline launch visually consistent.
class AppText {
  AppText._();
  static TextStyle syne(
    double size, {
    Color? color,
    FontWeight weight = FontWeight.w800,
  }) => TextStyle(
    fontFamily: 'BarlowCondensed',
    fontSize: size < 16 ? 16 : size,
    fontWeight: weight,
    color: color ?? AppColors.textPrimary,
    letterSpacing: 0,
    height: 1.05,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
  static TextStyle body(
    double size, {
    Color? color,
    FontWeight weight = FontWeight.w400,
  }) => TextStyle(
    fontFamily: 'Barlow',
    fontSize: size < 12 ? 12 : size,
    fontWeight: weight,
    color: color ?? AppColors.textPrimary,
    height: 1.4,
  );
  static TextStyle mono(
    double size, {
    Color? color,
    FontWeight weight = FontWeight.w600,
  }) => TextStyle(
    fontFamily: 'Barlow',
    fontSize: size < 11 ? 11 : size,
    fontWeight: weight,
    color: color ?? AppColors.textSecondary,
    letterSpacing: .45,
    height: 1.25,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

ThemeData buildAppTheme() {
  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadii.sm),
  );
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: AppColors.brightness,
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    secondary: AppColors.info,
    surface: AppColors.surface1,
    onSurface: AppColors.textPrimary,
    error: AppColors.error,
    outline: AppColors.border2,
    outlineVariant: AppColors.border1,
  );
  final baseText = (AppColors.isLight ? ThemeData.light() : ThemeData.dark())
      .textTheme
      .apply(
        fontFamily: 'Barlow',
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      );
  return ThemeData(
    useMaterial3: true,
    brightness: AppColors.brightness,
    fontFamily: 'Barlow',
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: scheme,
    textTheme: baseText.copyWith(
      displayLarge: AppText.syne(42),
      headlineLarge: AppText.syne(36),
      headlineMedium: AppText.syne(28),
      titleLarge: AppText.syne(24),
      titleMedium: AppText.syne(20),
      titleSmall: AppText.body(14, weight: FontWeight.w600),
      bodyLarge: AppText.body(15),
      bodyMedium: AppText.body(14),
      bodySmall: AppText.body(12, color: AppColors.textSecondary),
      labelLarge: AppText.body(14, weight: FontWeight.w600),
      labelSmall: AppText.mono(11),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: AppText.syne(26),
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface1,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        side: BorderSide(color: AppColors.border1),
      ),
    ),
    dividerColor: AppColors.border1,
    dividerTheme: DividerThemeData(
      color: AppColors.border1,
      thickness: 1,
      space: 24,
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(44, 44),
        foregroundColor: AppColors.textPrimary,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.ink,
        foregroundColor: AppColors.onInk,
        minimumSize: const Size(44, 44),
        elevation: 0,
        shape: shape,
        textStyle: AppText.body(14, weight: FontWeight.w600),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.ink,
        foregroundColor: AppColors.onInk,
        minimumSize: const Size(44, 44),
        shape: shape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        backgroundColor: AppColors.surface1,
        side: BorderSide(color: AppColors.border2),
        minimumSize: const Size(44, 44),
        shape: shape,
        textStyle: AppText.body(14, weight: FontWeight.w600),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.info,
        minimumSize: const Size(44, 44),
        textStyle: AppText.body(13, weight: FontWeight.w600),
        shape: shape,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.ink
              : AppColors.surface1,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.onInk
              : AppColors.textPrimary,
        ),
        textStyle: WidgetStatePropertyAll(
          AppText.body(13, weight: FontWeight.w600),
        ),
        minimumSize: const WidgetStatePropertyAll(Size(44, 44)),
        shape: WidgetStatePropertyAll(shape),
        side: WidgetStatePropertyAll(BorderSide(color: AppColors.border2)),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surface1,
      selectedColor: AppColors.ink,
      secondarySelectedColor: AppColors.ink,
      checkmarkColor: AppColors.onInk,
      labelStyle: AppText.body(13, weight: FontWeight.w600).copyWith(
        color: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.onInk
              : AppColors.textPrimary,
        ),
      ),
      secondaryLabelStyle: AppText.body(
        13,
        weight: FontWeight.w600,
        color: AppColors.onInk,
      ),
      side: BorderSide(color: AppColors.border1),
      shape: shape,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: AppColors.ink,
      inactiveTrackColor: AppColors.surface3,
      thumbColor: AppColors.ink,
      overlayColor: AppColors.ink.withValues(alpha: .08),
      trackHeight: 5,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.onInk
            : AppColors.textSecondary,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.ink
            : AppColors.surface3,
      ),
      trackOutlineColor: WidgetStatePropertyAll(AppColors.border2),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.ink
            : Colors.transparent,
      ),
      checkColor: WidgetStatePropertyAll(AppColors.onInk),
      shape: shape,
    ),
    listTileTheme: ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      minVerticalPadding: 12,
      iconColor: AppColors.textSecondary,
      titleTextStyle: AppText.body(14, weight: FontWeight.w600),
      subtitleTextStyle: AppText.body(12, color: AppColors.textSecondary),
    ),
    expansionTileTheme: ExpansionTileThemeData(
      backgroundColor: AppColors.surface1,
      collapsedBackgroundColor: AppColors.surface1,
      iconColor: AppColors.textPrimary,
      collapsedIconColor: AppColors.textSecondary,
      textColor: AppColors.textPrimary,
      collapsedTextColor: AppColors.textPrimary,
      tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        side: BorderSide(color: AppColors.border1),
      ),
      collapsedShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        side: BorderSide(color: AppColors.border1),
      ),
    ),
    dataTableTheme: DataTableThemeData(
      headingRowColor: WidgetStatePropertyAll(AppColors.surface3),
      headingTextStyle: AppText.body(12, weight: FontWeight.w600),
      dataTextStyle: AppText.body(12),
      horizontalMargin: 12,
      columnSpacing: 16,
      headingRowHeight: 44,
      dataRowMinHeight: 48,
      dataRowMaxHeight: 64,
      dividerThickness: 1,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface1,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.xl),
      ),
      titleTextStyle: AppText.syne(24),
      contentTextStyle: AppText.body(14),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: AppColors.surface1,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
      ),
      dragHandleColor: AppColors.border2,
      showDragHandle: true,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.ink,
      contentTextStyle: AppText.body(14, color: AppColors.onInk),
      actionTextColor: AppColors.onInk,
      behavior: SnackBarBehavior.floating,
      shape: shape,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: AppColors.ink),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface1,
      hintStyle: AppText.body(14, color: AppColors.textSecondary),
      labelStyle: AppText.body(13, color: AppColors.textSecondary),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.sm),
        borderSide: BorderSide(color: AppColors.border2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.sm),
        borderSide: BorderSide(color: AppColors.ink, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.sm),
        borderSide: BorderSide(color: AppColors.error),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    ),
  );
}
