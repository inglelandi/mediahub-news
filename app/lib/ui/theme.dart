import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colour tokens: the Flipboard-derived set (docs/flipboard-reference.md
/// section 7) the feed uses, plus the owner's 2026-12-21 design canvas
/// palette (ink, lines, soft surfaces) the other screens use.
abstract final class MhColors {
  /// Petrol teal (docs/adr/0002): the brand mark, splash and the feed's
  /// source initial; deliberately not a red like Flipboard's.
  static const accent = Color(0xFF0E7C86);

  /// Canvas yellow (docs/adr/0002, amended 2026-12-22): the active tab mark,
  /// sliders and selected states outside the feed.
  static const highlight = Color(0xFFFFCC00);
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

  // Design canvas (2026-12-21).
  static const ink = Color(0xFF2C2A29);
  static const inkSecondary = Color(0xFF5C5C5C);
  static const inkMuted = Color(0xFF8A8A8A);
  static const line = Color(0xFFE6E6E3);
  static const soft = Color(0xFFF3F3F1);
  static const placeholder = Color(0xFFE7E7E4);
  static const remove = Color(0xFFB3261E);
  static const darkCard = Color(0xFF1E1E1E);
  static const darkSoft = Color(0xFF262626);
  static const darkRaised = Color(0xFF3A3A3A);
}

/// Headlines in a condensed grotesque, excerpts in a serif, as Flipboard does
/// with Fakt and Tiempos; Fira Sans Condensed and Source Serif 4 are the free
/// stand-ins, chosen because both cover Greek. UI text outside the feed is
/// Fira Sans, as on the design canvas.
ThemeData buildTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final base = ThemeData(
    brightness: brightness,
    colorSchemeSeed: MhColors.accent,
  );
  final onSurface = isDark ? Colors.white : MhColors.textPrimary;
  final muted = isDark ? MhColors.textInverse : MhColors.textTertiary;
  final ink = isDark ? MhColors.soft : MhColors.ink;
  final inkSecondary = isDark ? MhColors.textInverse : MhColors.inkSecondary;
  final sans = GoogleFonts.firaSansCondensedTextTheme(base.textTheme);
  final body = GoogleFonts.firaSansTextTheme(base.textTheme);
  TextStyle condensed(double size, double height) =>
      GoogleFonts.firaSansCondensed(
        fontSize: size,
        fontWeight: FontWeight.w600,
        height: height,
        color: ink,
      );
  return base.copyWith(
    scaffoldBackgroundColor: isDark ? MhColors.dark : MhColors.surface,
    colorScheme: base.colorScheme.copyWith(
      primary: MhColors.highlight,
      onPrimary: MhColors.ink,
      surface: isDark ? MhColors.dark : MhColors.surface,
      onSurface: onSurface,
      onSurfaceVariant: inkSecondary,
      outline: MhColors.inkMuted,
      outlineVariant: isDark ? MhColors.darkSurface : MhColors.line,
      surfaceContainerLowest: isDark ? MhColors.darkCard : MhColors.surface,
      surfaceContainer: isDark ? MhColors.darkSoft : MhColors.soft,
      surfaceContainerHighest: isDark ? MhColors.darkRaised : MhColors.surface,
    ),
    dividerColor: isDark ? MhColors.darkSurface : MhColors.surfaceTertiary,
    listTileTheme: ListTileThemeData(
      contentPadding: EdgeInsets.zero,
      iconColor: inkSecondary,
      titleTextStyle: body.titleMedium?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: ink,
      ),
      subtitleTextStyle: body.labelMedium?.copyWith(
        fontSize: 12,
        color: inkSecondary,
      ),
    ),
    textTheme: body.copyWith(
      // Cover title: 36 dp on the image.
      displayMedium: sans.displayMedium?.copyWith(
        fontSize: 36,
        fontWeight: FontWeight.w800,
        height: 1.05,
        color: Colors.white,
      ),
      // Screen title: 32 sp.
      displaySmall: condensed(32, 1.15),
      // Article title: 28 sp.
      headlineLarge: condensed(28, 1.15),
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
      // List-row title: 17 sp.
      titleLarge: condensed(17, 1.25),
      // Row and setting title: 15 sp.
      titleMedium: body.titleMedium?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: ink,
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
      // Article body: 18 sp serif.
      bodyLarge: GoogleFonts.sourceSerif4(
        fontSize: 18,
        height: 1.65,
        color: onSurface,
      ),
      // Helper text: 13 sp.
      bodySmall: body.bodySmall?.copyWith(
        fontSize: 13,
        height: 1.45,
        color: inkSecondary,
      ),
      // Section header: 12 sp, upper case, tracked.
      labelLarge: body.labelLarge?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.72,
        color: inkSecondary,
      ),
      // Meta line: 12 sp.
      labelMedium: body.labelMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: inkSecondary,
      ),
      labelSmall: sans.labelSmall?.copyWith(fontSize: 12, color: muted),
    ),
  );
}
