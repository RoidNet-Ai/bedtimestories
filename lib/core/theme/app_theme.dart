import 'package:material_ui/material_ui.dart';

class AppColors {
  static const Color seed = Color(0xFF3B4472); // night indigo
  static const Color paper = Color(0xFFFBF7EE); // warm cream page
  static const Color ink = Color(0xFF22242E);
  static const Color paperDark = Color(0xFF15161C);
  static const Color inkDark = Color(0xFFEDE7D9);
}

class AppTheme {
  /// Arabic text is always drawn in Almarai, bundled with the app
  /// (assets/fonts/almarai, SIL OFL 1.1). In Arabic the whole theme switches to
  /// Almarai so digits inside Arabic sentences match; in any other locale it
  /// stays as the fallback that picks up Arabic glyphs.
  static ThemeData build(Brightness brightness, {bool arabic = false}) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      brightness: brightness,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: arabic ? 'Almarai' : null,
      scaffoldBackgroundColor:
          brightness == Brightness.light ? AppColors.paper : AppColors.paperDark,
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      appBarTheme: const AppBarTheme(centerTitle: false),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(64),
          textStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            fontFamily: arabic ? 'Almarai' : null,
            fontFamilyFallback: const ['Almarai'],
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(fontFamilyFallback: const ['Almarai']),
      primaryTextTheme:
          base.primaryTextTheme.apply(fontFamilyFallback: const ['Almarai']),
    );
  }

  /// The reading page: large, high-contrast, comfortable in dim light.
  static TextStyle pageText(Brightness brightness) => TextStyle(
        fontFamily: 'Almarai',
        fontSize: 30,
        height: 1.85,
        fontWeight: FontWeight.w500,
        color: brightness == Brightness.light ? AppColors.ink : AppColors.inkDark,
      );
}
