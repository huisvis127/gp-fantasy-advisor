import 'package:flutter/material.dart';

/// Polewise neon, igual que Polewise Moto 1.9.30 (88).
/// Tokens: docs/design/GUIA-DISENO-F1.md y la referencia
/// PoleWiseGP/docs/design-system/design-tokens.json (tema base de Play).
/// Sporting colors and numbers belong to f1_visual_identity.dart.
class AppColors {
  AppColors._();
  static Brightness brightness = Brightness.dark;
  static bool get isLight => brightness == Brightness.light;
  static Color _p(int dark, int light) => Color(isLight ? light : dark);

  // --bg, --bg-2, --surface-1..4
  static Color get background => _p(0xFF08080B, 0xFFF4F6F9);
  static Color get background2 => _p(0xFF0B0B10, 0xFFEDF1F5);
  static Color get surface1 => _p(0xFF101015, 0xFFFFFFFF);
  static Color get surface2 => _p(0xFF16161D, 0xFFFFFFFF);
  static Color get surface3 => _p(0xFF1E1E27, 0xFFF5F7FA);
  static Color get surface4 => _p(0xFF262631, 0xFFE8EDF2);
  // --t1, --t2, --t3
  static Color get textPrimary => _p(0xFFF7F7FB, 0xFF161B22);
  static Color get textSecondary => _p(0xFFA2A2B4, 0xFF4B5563);
  static Color get textTertiary => _p(0xFF62626F, 0xFF667085);
  // --b1, --b2 (opacos sobre el fondo para que los bordes no se sumen)
  static Color get border1 => _p(0x14FFFFFF, 0x1F1D2939);
  static Color get border2 => _p(0x24FFFFFF, 0x301D2939);
  static Color get border3 => _p(0x38FFFFFF, 0x471D2939);
  // Neones
  static Color get lime => _p(0xFFC8FF00, 0xFF557600);
  static Color get lime2 => _p(0xFF9BFF2E, 0xFF456400);
  static Color get cyan => _p(0xFF00E5FF, 0xFF007786);
  static Color get magenta => _p(0xFFFF3CB8, 0xFFB32678);
  static Color get violet => _p(0xFF9B5CFF, 0xFF6842A6);
  static Color get orange => _p(0xFFFF7A1A, 0xFFA64900);
  static Color get boost => _p(0xFFFF2BD6, 0xFFB51D92);
  static Color get gold => _p(0xFFFFD700, 0xFF8B6900);
  static Color get silver => _p(0xFFC7C9D6, 0xFF5B6472);
  static Color get bronze => _p(0xFFDCA375, 0xFF97531B);
  static Color get entityUnknown => _p(0xFF3A3A46, 0xFF687386);
  // Segmentos por sesión: --seg-q2 / --seg-sprint / --seg-race
  static Color get segQualifying => _p(0xFFB14DFF, 0xFF6842A6);
  static Color get segSprint => _p(0xFF00E5FF, 0xFF007786);
  static Color get segRace => _p(0xFFC8FF00, 0xFF557600);
  static Color get segOther => _p(0xFF4A4A58, 0xFF98A2B3);
  // Estados
  static Color get ok => _p(0xFF00E096, 0xFF08794E);
  static Color get warning => _p(0xFFFFB833, 0xFF8A5A00);
  static Color get error => _p(0xFFFF4466, 0xFFB4233E);
  static Color get info => cyan;

  /// --brand: la acción principal es lima con texto oscuro (--t-on-neon).
  static Color get primary => lime;
  static Color get onPrimary => _p(0xFF08080B, 0xFFFFFFFF);
  static Color get ink => lime;
  static Color get onInk => onPrimary;

  static Color soft(Color c) => c.withValues(alpha: isLight ? .10 : .12);

  // Compatibility aliases.
  static Color get glassFill => _p(0x0AFFFFFF, 0x09162232);
  static Color get glassStrong => _p(0x12FFFFFF, 0x11162232);
  static Color get glassBorder => border1;
  static Color get accentCyan => cyan;
  static Color get accentLime => lime;
  static Color get accentMagenta => magenta;
  static Color get accentViolet => violet;
  static Color get accentOrange => orange;
  static Color get backgroundDeep => background;
}

/// Brillos y degradados de Polewise Moto (--page-glow, --glow-*, --grad-card).
class AppEffects {
  AppEffects._();
  static List<BoxShadow> glow(Color c, {double blur = 24}) => AppColors.isLight
      ? [BoxShadow(color: c.withValues(alpha: .18), blurRadius: blur * .75)]
      : [
          BoxShadow(color: c.withValues(alpha: .5), spreadRadius: 1),
          BoxShadow(color: c.withValues(alpha: .33), blurRadius: blur),
        ];
  static List<Shadow> textGlow(Color c) => AppColors.isLight
      ? const []
      : [Shadow(color: c.withValues(alpha: .45), blurRadius: 12)];
  static LinearGradient get card => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: AppColors.isLight
        ? const [Color(0xFFFFFFFF), Color(0xFFFAFBFC)]
        : const [Color(0x0AFFFFFF), Color(0x04FFFFFF)],
  );
  static const pageGlowTop = RadialGradient(
    center: Alignment(-0.84, -1.16),
    radius: 1.1,
    colors: [Color(0x249B5CFF), Color(0x009B5CFF)],
  );
  static const pageGlowBottom = RadialGradient(
    center: Alignment(0.84, 1.16),
    radius: 1.0,
    colors: [Color(0x1C00E5FF), Color(0x0000E5FF)],
  );
  static LinearGradient get brand => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.lime, AppColors.lime2],
  );
}

class AppRadii {
  AppRadii._();
  static const double xs = 7, sm = 10, md = 14, lg = 20, xl = 26;
}

class AppSpacing {
  AppSpacing._();
  static const double xs = 4, sm = 8, md = 16, lg = 24, xl = 32;
  static const screen = EdgeInsets.fromLTRB(14, 16, 14, 24);
}

/// Syne (títulos), DM Sans (texto) y JetBrains Mono (cifras y etiquetas),
/// como Polewise Moto.
/// Bundled fonts keep the first offline launch visually consistent.
class AppText {
  AppText._();
  static const display = 'Syne';
  static const bodyFamily = 'DMSans';
  static const monoFamily = 'JetBrainsMono';
  static TextStyle syne(
    double size, {
    Color? color,
    FontWeight weight = FontWeight.w700,
  }) => TextStyle(
    fontFamily: display,
    fontSize: size < 16 ? 16 : size,
    fontWeight: weight,
    color: color ?? AppColors.textPrimary,
    letterSpacing: -0.01 * size,
    height: 1.06,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
  static TextStyle body(
    double size, {
    Color? color,
    FontWeight weight = FontWeight.w400,
  }) => TextStyle(
    fontFamily: bodyFamily,
    fontSize: size < 12 ? 12 : size,
    fontWeight: weight,
    color: color ?? AppColors.textPrimary,
    height: 1.45,
  );
  static TextStyle mono(
    double size, {
    Color? color,
    FontWeight weight = FontWeight.w700,
  }) => TextStyle(
    fontFamily: monoFamily,
    fontSize: size < 11 ? 11 : size,
    // JetBrains Mono va incluida en 500 y 800, como en Polewise Moto.
    fontWeight: weight.value >= 600 ? FontWeight.w800 : FontWeight.w500,
    color: color ?? AppColors.textSecondary,
    letterSpacing: .14 * (size < 11 ? 11 : size) / 2,
    height: 1.25,
    fontFeatures: const [
      FontFeature.tabularFigures(),
      FontFeature.slashedZero(),
    ],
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
        fontFamily: AppText.bodyFamily,
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      );
  return ThemeData(
    useMaterial3: true,
    brightness: AppColors.brightness,
    fontFamily: AppText.bodyFamily,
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
