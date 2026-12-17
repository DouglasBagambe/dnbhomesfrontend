import 'package:flutter/material.dart';
import 'tokens.dart';

abstract final class AppTheme {
  static TextTheme _text(Color ink, Color muted) {
    TextStyle display(double size, double height, FontWeight weight,
            [double spacing = 0]) =>
        TextStyle(
            fontFamily: AppFonts.display,
            fontSize: size,
            height: height,
            fontWeight: weight,
            letterSpacing: spacing,
            color: ink);
    TextStyle body(double size, double height, FontWeight weight,
            [Color? color]) =>
        TextStyle(
            fontFamily: AppFonts.body,
            fontSize: size,
            height: height,
            fontWeight: weight,
            color: color ?? ink);
    return TextTheme(
      displayLarge: display(44, 1.05, FontWeight.w500, -1),
      displayMedium: display(38, 1.06, FontWeight.w500, -.8),
      displaySmall: display(34, 1.08, FontWeight.w500, -.5),
      headlineLarge: display(30, 1.1, FontWeight.w500, -.4),
      headlineMedium: display(26, 1.15, FontWeight.w500, -.3),
      headlineSmall: display(21, 1.2, FontWeight.w500, -.2),
      titleLarge: display(19, 1.25, FontWeight.w600),
      titleMedium: body(16, 1.3, FontWeight.w600),
      titleSmall: body(14, 1.3, FontWeight.w600),
      bodyLarge: body(16, 1.5, FontWeight.w400),
      bodyMedium: body(14, 1.45, FontWeight.w400),
      bodySmall: body(12, 1.4, FontWeight.w400, muted),
      labelLarge: body(14, 1.2, FontWeight.w600),
      labelMedium: body(12, 1.2, FontWeight.w600),
      labelSmall: body(11, 1.2, FontWeight.w600),
    );
  }

  static ThemeData get light => _build(
        brightness: Brightness.light,
        canvas: AppColors.canvas,
        surface: AppColors.surface,
        raised: AppColors.sunken,
        ink: AppColors.ink,
        muted: AppColors.muted,
        primary: AppColors.brand,
        onPrimary: AppColors.onBrand,
        line: AppColors.line,
        outline: AppColors.strongLine,
        danger: AppColors.danger,
        palette: HomesPalette.light,
      );

  static ThemeData get dark => _build(
        brightness: Brightness.dark,
        canvas: AppColors.darkCanvas,
        surface: AppColors.darkSurface,
        raised: AppColors.darkRaised,
        ink: AppColors.darkInk,
        muted: AppColors.darkMuted,
        primary: AppColors.ember,
        onPrimary: AppColors.onEmber,
        line: AppColors.darkLine,
        outline: const Color(0xFF3A3B34),
        danger: AppColors.darkDanger,
        palette: HomesPalette.dark,
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color canvas,
    required Color surface,
    required Color raised,
    required Color ink,
    required Color muted,
    required Color primary,
    required Color onPrimary,
    required Color line,
    required Color outline,
    required Color danger,
    required HomesPalette palette,
  }) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: palette.softBrand,
      onPrimaryContainer: dark ? ink : primary,
      secondary: palette.accent,
      onSecondary: dark ? onPrimary : AppColors.deep,
      secondaryContainer: palette.softAccent,
      onSecondaryContainer: palette.accentText,
      tertiary: palette.accent,
      onTertiary: onPrimary,
      error: danger,
      onError: dark ? AppColors.deep : Colors.white,
      surface: surface,
      onSurface: ink,
      onSurfaceVariant: muted,
      surfaceContainerLowest: canvas,
      surfaceContainerLow: surface,
      surfaceContainer: surface,
      surfaceContainerHigh: raised,
      surfaceContainerHighest: raised,
      outline: outline,
      outlineVariant: line,
      inverseSurface: ink,
      onInverseSurface: canvas,
      shadow: Colors.black,
      scrim: Colors.black,
    );
    final text = _text(ink, muted);
    final pill = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill));
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      extensions: [palette],
      scaffoldBackgroundColor: canvas,
      canvasColor: canvas,
      fontFamily: AppFonts.body,
      textTheme: text,
      dividerColor: line,
      dividerTheme: DividerThemeData(color: line, thickness: 1, space: 1),
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: canvas,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.headlineSmall,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: line),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: TextStyle(color: muted, fontWeight: FontWeight.w400),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: primary, width: 1.6),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 66,
        backgroundColor: dark ? canvas : surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected)
                ? (dark ? palette.accent : primary)
                : muted)),
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
            fontFamily: AppFonts.body,
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? ink : muted)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
          backgroundColor: surface,
          surfaceTintColor: Colors.transparent,
          showDragHandle: true,
          dragHandleColor: outline,
          shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppRadius.xl)))),
      dialogTheme: DialogThemeData(
          backgroundColor: surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.xl))),
      snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: ink,
          contentTextStyle: TextStyle(
              fontFamily: AppFonts.body, color: canvas, fontSize: 14),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md))),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 22),
          shape: pill,
          textStyle: const TextStyle(
              fontFamily: AppFonts.body,
              fontSize: 15,
              fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
              foregroundColor: ink,
              minimumSize: const Size(48, 50),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              side: BorderSide(color: outline),
              shape: pill,
              textStyle: const TextStyle(
                  fontFamily: AppFonts.body,
                  fontSize: 15,
                  fontWeight: FontWeight.w600))),
      textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
              foregroundColor: dark ? palette.accentText : palette.accentText,
              textStyle: const TextStyle(
                  fontFamily: AppFonts.body, fontWeight: FontWeight.w600))),
      iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(
              foregroundColor: ink, minimumSize: const Size(44, 44))),
      segmentedButtonTheme: SegmentedButtonThemeData(
          style: SegmentedButton.styleFrom(
              selectedBackgroundColor: primary,
              selectedForegroundColor: onPrimary,
              side: BorderSide(color: line),
              shape: pill)),
      tabBarTheme: TabBarThemeData(
          labelColor: ink,
          unselectedLabelColor: muted,
          dividerColor: line,
          indicatorColor: palette.accent,
          indicatorSize: TabBarIndicatorSize.label,
          labelStyle: const TextStyle(
              fontFamily: AppFonts.body, fontWeight: FontWeight.w700)),
      chipTheme: ChipThemeData(
        backgroundColor: canvas,
        selectedColor: primary,
        checkmarkColor: onPrimary,
        side: BorderSide(color: outline),
        shape: pill,
        labelStyle: TextStyle(
            fontFamily: AppFonts.body,
            color: ink,
            fontSize: 13,
            fontWeight: FontWeight.w600),
        secondaryLabelStyle: TextStyle(
            fontFamily: AppFonts.body,
            color: onPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w700),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: primary),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: primary, foregroundColor: onPrimary, shape: pill),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      }),
    );
  }
}
