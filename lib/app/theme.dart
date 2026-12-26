import 'package:material_ui/material_ui.dart';

const primary = Color(0xff155e75);
const mint = Color(0xffccfbf1);
const accent = Color(0xff14b8a6);
const ink = Color(0xff17211f);
const background = Color(0xfff5f9f7);

ThemeData softTeal() {
  final scheme = ColorScheme.fromSeed(seedColor: primary).copyWith(
    primary: primary,
    primaryContainer: mint,
    onPrimaryContainer: primary,
    secondary: accent,
    onSecondary: ink,
    surface: Colors.white,
    onSurface: ink,
    onSurfaceVariant: const Color(0xff526669),
    error: const Color(0xffbe123c),
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    fontFamily: 'Outfit',
    appBarTheme: const AppBarThemeData(
      backgroundColor: background,
      foregroundColor: ink,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.bold,
        color: ink,
        fontFamily: 'Outfit',
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 1,
      shadowColor: const Color(0x33204d48),
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xffd8e6e2)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xffd8e6e2)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: mint,
      height: 72,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: accent,
      foregroundColor: ink,
    ),
  );
}
