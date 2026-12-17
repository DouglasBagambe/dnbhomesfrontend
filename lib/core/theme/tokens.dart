import 'package:flutter/material.dart';

/// Homes design tokens.
///
/// Light mode is "Pine & Brass": warm ivory, deep pine, brass details.
/// Dark mode is "After Dark": near-black with a restrained ember accent,
/// used only where it should pull the eye (primary actions, Reels, saves).
abstract final class AppColors {
  // Light — Pine & Brass
  static const canvas = Color(0xFFF6F2EA);
  static const surface = Color(0xFFFFFDF8);
  static const sunken = Color(0xFFEFE9DD);
  static const ink = Color(0xFF18201C);
  static const muted = Color(0xFF6B6455);
  static const line = Color(0xFFE2DACB);
  static const strongLine = Color(0xFFD3C8B3);
  static const brand = Color(0xFF17382F);
  static const onBrand = Color(0xFFF6F2EA);
  static const brass = Color(0xFFB08D57);
  static const brassText = Color(0xFF7A5C30);
  static const softBrand = Color(0xFFDCE6DF);
  static const softBrass = Color(0xFFEDE4D2);

  // Dark — After Dark
  static const darkCanvas = Color(0xFF0D0E0B);
  static const darkSurface = Color(0xFF161713);
  static const darkRaised = Color(0xFF1F201B);
  static const darkInk = Color(0xFFF5F3EE);
  static const darkMuted = Color(0xFFA3A29A);
  static const darkLine = Color(0xFF2A2B25);
  static const ember = Color(0xFFEE7444);
  static const emberText = Color(0xFFF49B74);
  static const onEmber = Color(0xFF0D0E0B);
  static const softEmber = Color(0xFF2B1B13);
  static const darkBrass = Color(0xFFCBA86E);

  // Shared
  static const deep = Color(0xFF0B1A16);
  static const danger = Color(0xFFB3261E);
  static const darkDanger = Color(0xFFFFB4AB);
  static const whatsapp = Color(0xFF1F8F4E);

  // Kept for older call sites.
  static const brandDark = ember;
  static const warm = sunken;
}

abstract final class AppFonts {
  static const display = 'Fraunces';
  static const body = 'Inter';
}

abstract final class AppSpace {
  static const xxs = 4.0,
      xs = 8.0,
      sm = 12.0,
      md = 16.0,
      gutter = 20.0,
      lg = 24.0,
      xl = 32.0,
      xxl = 48.0,
      huge = 64.0,
      display = 96.0;
}

abstract final class AppRadius {
  static const sm = 10.0, md = 14.0, lg = 18.0, xl = 24.0, pill = 999.0;
}

abstract final class AppMotion {
  static const fast = Duration(milliseconds: 160),
      normal = Duration(milliseconds: 220),
      slow = Duration(milliseconds: 320);
  static const curve = Curves.easeOutCubic;
}

abstract final class AppIconSize {
  static const sm = 18.0, md = 22.0, lg = 28.0;
}

abstract final class AppBreakpoints {
  static const compact = 420.0, tablet = 720.0;
}

/// Extra semantic colours that Material's ColorScheme has no slot for.
@immutable
class HomesPalette extends ThemeExtension<HomesPalette> {
  const HomesPalette({
    required this.accent,
    required this.accentText,
    required this.softBrand,
    required this.softAccent,
    required this.sunken,
    required this.muted,
    required this.line,
    required this.save,
    required this.verified,
    required this.onVerified,
  });

  /// Brass in light mode, ember in dark mode.
  final Color accent;
  final Color accentText;
  final Color softBrand;
  final Color softAccent;
  final Color sunken;
  final Color muted;
  final Color line;

  /// Colour of a filled "saved" heart.
  final Color save;
  final Color verified;
  final Color onVerified;

  static const light = HomesPalette(
    accent: AppColors.brass,
    accentText: AppColors.brassText,
    softBrand: AppColors.softBrand,
    softAccent: AppColors.softBrass,
    sunken: AppColors.sunken,
    muted: AppColors.muted,
    line: AppColors.line,
    save: AppColors.brass,
    verified: AppColors.softBrand,
    onVerified: AppColors.brand,
  );

  static const dark = HomesPalette(
    accent: AppColors.ember,
    accentText: AppColors.emberText,
    softBrand: AppColors.darkRaised,
    softAccent: AppColors.softEmber,
    sunken: AppColors.darkRaised,
    muted: AppColors.darkMuted,
    line: AppColors.darkLine,
    save: AppColors.ember,
    verified: AppColors.softEmber,
    onVerified: AppColors.emberText,
  );

  static HomesPalette of(BuildContext context) =>
      Theme.of(context).extension<HomesPalette>() ?? light;

  @override
  HomesPalette copyWith({Color? accent}) => HomesPalette(
        accent: accent ?? this.accent,
        accentText: accentText,
        softBrand: softBrand,
        softAccent: softAccent,
        sunken: sunken,
        muted: muted,
        line: line,
        save: save,
        verified: verified,
        onVerified: onVerified,
      );

  @override
  HomesPalette lerp(HomesPalette? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return HomesPalette(
      accent: l(accent, other.accent),
      accentText: l(accentText, other.accentText),
      softBrand: l(softBrand, other.softBrand),
      softAccent: l(softAccent, other.softAccent),
      sunken: l(sunken, other.sunken),
      muted: l(muted, other.muted),
      line: l(line, other.line),
      save: l(save, other.save),
      verified: l(verified, other.verified),
      onVerified: l(onVerified, other.onVerified),
    );
  }
}
