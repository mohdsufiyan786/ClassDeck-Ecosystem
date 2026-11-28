import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;

  // Brand palette
  static const Color brandPrimary = Color(0xFF2563EB); // Vibrant Modern Blue (matches Home Screen)
  static const Color brandAccent = Color(0xFFFFC107); // Amber

  static const Color _ink = Color(0xFF0B1020);
  static const Color _lightBg = Color(0xFFFFFFFF);
  static const Color _darkBg = Color(0xFF0B1020);
  static const Color _darkSurface = Color(0xFF111A33);

  ThemeData get lightTheme {
    final colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: brandPrimary,
      onPrimary: Colors.white,
      secondary: brandAccent,
      onSecondary: _ink,
      error: const Color(0xFFB3261E),
      onError: Colors.white,
      surface: Colors.white,
      onSurface: _ink,
      surfaceContainerHighest: const Color(0xFFF0F2FA),
      outline: const Color(0x1A0B1020),
      shadow: const Color(0x220B1020),
      tertiary: const Color(0xFF4F46E5),
      onTertiary: Colors.white,
    );
    final baseText = GoogleFonts.outfitTextTheme();
    final textTheme = baseText.apply(
      bodyColor: _ink,
      displayColor: _ink,
    ).copyWith(
      displayLarge: baseText.displayLarge?.copyWith(fontWeight: FontWeight.w700),
      displayMedium: baseText.displayMedium?.copyWith(fontWeight: FontWeight.w700),
      displaySmall: baseText.displaySmall?.copyWith(fontWeight: FontWeight.w700),
      headlineLarge: baseText.headlineLarge?.copyWith(fontWeight: FontWeight.w700),
      headlineMedium: baseText.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
      headlineSmall: baseText.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
      titleLarge: baseText.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: baseText.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      titleSmall: baseText.titleSmall?.copyWith(fontWeight: FontWeight.w700),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: _lightBg,
      visualDensity: VisualDensity.standard,
      fontFamily: GoogleFonts.outfit().fontFamily,
      textTheme: textTheme,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: _ink,
        elevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: brandPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.onSurface,
          side: BorderSide(color: colorScheme.onSurface.withOpacity(0.10)),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest,
        hintStyle: TextStyle(color: colorScheme.onSurface.withOpacity(0.55)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.black.withOpacity(0.08),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surfaceContainerHighest,
        selectedColor: brandAccent.withOpacity(0.25),
        side: BorderSide(color: colorScheme.onSurface.withOpacity(0.08)),
        labelStyle: TextStyle(
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurface.withOpacity(0.82),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: brandPrimary,
        unselectedItemColor: colorScheme.onSurface.withOpacity(0.55),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
    );
  }

  ThemeData get darkTheme {
    final colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: brandPrimary,
      onPrimary: Colors.white,
      secondary: brandAccent,
      onSecondary: _ink,
      error: const Color(0xFFF2B8B5),
      onError: _ink,
      surface: _darkSurface,
      onSurface: const Color(0xFFE9ECF8),
      surfaceContainerHighest: const Color(0xFF182048),
      outline: const Color(0x33E9ECF8),
      shadow: const Color(0x66000000),
      tertiary: const Color(0xFF818CF8),
      onTertiary: _ink,
    );
    final darkBase = GoogleFonts.outfitTextTheme(ThemeData.dark().textTheme);
    final darkText = darkBase
        .apply(
          bodyColor: const Color(0xFFE9ECF8),
          displayColor: const Color(0xFFE9ECF8),
        )
        .copyWith(
          displayLarge: darkBase.displayLarge?.copyWith(fontWeight: FontWeight.w700),
          displayMedium: darkBase.displayMedium?.copyWith(fontWeight: FontWeight.w700),
          displaySmall: darkBase.displaySmall?.copyWith(fontWeight: FontWeight.w700),
          headlineLarge: darkBase.headlineLarge?.copyWith(fontWeight: FontWeight.w700),
          headlineMedium: darkBase.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
          headlineSmall: darkBase.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          titleLarge: darkBase.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          titleMedium: darkBase.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          titleSmall: darkBase.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: _darkBg,
      visualDensity: VisualDensity.standard,
      fontFamily: GoogleFonts.outfit().fontFamily,
      textTheme: darkText,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: Color(0xFFE9ECF8),
        elevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: brandPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.onSurface,
          side: BorderSide(color: colorScheme.onSurface.withOpacity(0.14)),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest,
        hintStyle: TextStyle(color: colorScheme.onSurface.withOpacity(0.55)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: _darkSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surfaceContainerHighest,
        selectedColor: brandAccent.withOpacity(0.22),
        side: BorderSide(color: colorScheme.onSurface.withOpacity(0.10)),
        labelStyle: TextStyle(
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurface.withOpacity(0.82),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: _darkSurface,
        selectedItemColor: brandAccent,
        unselectedItemColor: colorScheme.onSurface.withOpacity(0.60),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
    );
  }

  void setThemeMode(ThemeMode mode) {
    if (_themeMode != mode) {
      _themeMode = mode;
      notifyListeners();
    }
  }

  void toggleDarkMode() {
    _themeMode = _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }
}
