import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Night identity: deep indigo ground, moonlight cream, plum accent. Soft,
/// generous corners; a picture-book feel rather than a utility app.
class AppColors {
  static const Color indigo = Color(0xFF1B1F3B);
  static const Color indigoDeep = Color(0xFF12152A);
  static const Color indigoSoft = Color(0xFF2A3055);
  static const Color cream = Color(0xFFF7EFDD);
  static const Color moonlight = Color(0xFFF1DFB2);
  static const Color plum = Color(0xFF7C3F5D);
  static const Color plumLight = Color(0xFFC98AA8);
  static const Color sage = Color(0xFF7E9C86);
}

class AppTheme {
  /// Arabic text is always drawn in Almarai, bundled with the app
  /// (assets/fonts/almarai, SIL OFL 1.1). In Arabic the whole theme switches to
  /// Almarai so digits inside Arabic sentences match; in any other locale it
  /// stays as the fallback that picks up Arabic glyphs.
  static ThemeData build(Brightness brightness, {bool arabic = false}) {
    final dark = brightness == Brightness.dark;
    // The app draws with faces it carries, never with the device's.
    final family = arabic ? 'Almarai' : 'Noto Sans';
    final fallback = arabic ? const ['Noto Sans'] : const ['Almarai'];
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.plum,
      brightness: brightness,
    ).copyWith(
      surface: dark ? AppColors.indigo : AppColors.cream,
      primary: dark ? AppColors.moonlight : AppColors.plum,
      secondary: dark ? AppColors.plumLight : AppColors.sage,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: family,
      scaffoldBackgroundColor: dark ? AppColors.indigoDeep : AppColors.cream,
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: dark ? AppColors.indigo : const Color(0xFFFDF8EC),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.transparent,
        foregroundColor: dark ? AppColors.cream : AppColors.indigo,
        elevation: 0,
        // A transparent AppBar makes Flutter guess the bar is dark and draw
        // white status icons, which vanish on the cream ground. Say it
        // explicitly so the icons follow the page, not the guess.
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
          statusBarBrightness: dark ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness:
              dark ? Brightness.light : Brightness.dark,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(64),
          backgroundColor: dark ? AppColors.plumLight : AppColors.plum,
          foregroundColor: dark ? AppColors.indigoDeep : AppColors.cream,
          textStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            fontFamily: family,
            fontFamilyFallback: fallback,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: dark ? AppColors.indigo : const Color(0xFFF2E7CF),
        indicatorColor: (dark ? AppColors.plumLight : AppColors.plum)
            .withValues(alpha: 0.25),
        labelTextStyle: WidgetStatePropertyAll(TextStyle(
          fontSize: 12,
          fontFamily: family,
          fontFamilyFallback: fallback,
        )),
      ),
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(fontFamilyFallback: fallback),
      primaryTextTheme:
          base.primaryTextTheme.apply(fontFamilyFallback: fallback),
    );
  }

  /// The reading page: large, high-contrast, comfortable in dim light.
  static TextStyle pageText(Brightness brightness) => TextStyle(
        // The story text is Arabic; Almarai draws it. Noto Sans stands behind it
        // so a Latin word or a character Almarai lacks still comes from a face
        // the app carries rather than from the device.
        fontFamily: 'Almarai',
        fontFamilyFallback: const ['Noto Sans'],
        fontSize: 30,
        height: 1.85,
        fontWeight: FontWeight.w500,
        color: brightness == Brightness.dark
            ? const Color(0xFFF3EAD6)
            : const Color(0xFF2A2536),
      );
}
