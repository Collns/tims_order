import 'package:material_ui/material_ui.dart';

/// Colours and theme based on the Tim Hortons brand (red, white, coffee brown).
class AppTheme {
  AppTheme._();

  static const Color timsRed = Color(0xFFC8102E);
  static const Color coffeeBrown = Color(0xFF4E342E);
  static const Color cream = Color(0xFFFFF8F0);

  /// The single light theme used across the app.
  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: timsRed,
      primary: timsRed,
      onPrimary: Colors.white,
      secondary: coffeeBrown,
      onSecondary: Colors.white,
      surface: cream,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: cream,
      appBarTheme: const AppBarTheme(
        backgroundColor: timsRed,
        foregroundColor: Colors.white,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: timsRed.withAlpha(40),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: timsRed,
        foregroundColor: Colors.white,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: timsRed,
          foregroundColor: Colors.white,
        ),
      ),
      cardTheme: const CardThemeData(color: Colors.white),
    );
  }
}
