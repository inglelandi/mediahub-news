import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colour tokens from docs/flipboard-reference.md section 7.
abstract final class MhColors {
  // shortcut: placeholder accent until the brand colour is chosen; Flipboard
  // red is deliberately not used.
  static const accent = Color(0xFFD62828);
  static const textPrimary = Color(0xFF262626);
  static const textSecondary = Color(0xFF555555);
  static const textTertiary = Color(0xFF747474);
  static const textInverse = Color(0xFFBCBCBC);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceSecondary = Color(0xFFF7F7F7);
  static const surfaceTertiary = Color(0xFFEEEEEE);
  static const dark = Color(0xFF141414);
  static const darkSurface = Color(0xFF333333);
  static const scrim = Color(0x99111111);
}

/// Headlines in a condensed grotesque, excerpts in a serif, as Flipboard does
/// with Fakt and Tiempos; Fira Sans Condensed and Source Serif 4 are the free
/// stand-ins, chosen because both cover Greek.
ThemeData buildTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final base = ThemeData(
    brightness: brightness,
    colorSchemeSeed: MhColors.accent,
  );
  final onSurface = isDark ? Colors.white : MhColors.textPrimary;
  final muted = isDark ? MhColors.textInverse : MhColors.textTertiary;
  final sans = GoogleFonts.firaSansCondensedTextTheme(base.textTheme);
  return base.copyWith(
    scaffoldBackgroundColor: isDark ? MhColors.dark : MhColors.surface,
    colorScheme: base.colorScheme.copyWith(
      primary: MhColors.accent,
      surface: isDark ? MhColors.dark : MhColors.surface,
      onSurface: onSurface,
    ),
    dividerColor: isDark ? MhColors.darkSurface : MhColors.surfaceTertiary,
    textTheme: sans.copyWith(
      // Cover title: 36 dp on the image.
      displayMedium: sans.displayMedium?.copyWith(
        fontSize: 36,
        fontWeight: FontWeight.w800,
        height: 1.05,
        color: Colors.white,
      ),
      // Post title: 22 sp, up to 4 lines.
      headlineMedium: sans.headlineMedium?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 1.15,
        color: onSurface,
      ),
      // Small post title: 19 sp.
      headlineSmall: sans.headlineSmall?.copyWith(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        height: 1.15,
        color: onSurface,
      ),
      // Publisher line: 15 sp.
      titleSmall: sans.titleSmall?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: muted,
      ),
      // Excerpt: 14 sp serif.
      bodyMedium: GoogleFonts.sourceSerif4(
        fontSize: 14,
        height: 1.4,
        color: isDark ? MhColors.textInverse : MhColors.textSecondary,
      ),
      // Article body: 17 sp serif.
      bodyLarge: GoogleFonts.sourceSerif4(
        fontSize: 17,
        height: 1.5,
        color: onSurface,
      ),
      labelSmall: sans.labelSmall?.copyWith(fontSize: 12, color: muted),
    ),
  );
}
