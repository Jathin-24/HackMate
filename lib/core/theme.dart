import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const lavender = Color(0xFFE9E2FF);
  static const pink = Color(0xFFFFE1EB);
  static const mint = Color(0xFFDDF5E9);
  static const peach = Color(0xFFFFE8D8);
  static ThemeData light() => ThemeData(
    useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF8872D8), brightness: Brightness.light, surface: const Color(0xFFFFFCFA)),
    scaffoldBackgroundColor: const Color(0xFFFFFCFA), textTheme: GoogleFonts.nunitoSansTextTheme(),
    cardTheme: CardThemeData(color: Colors.white, elevation: 1, shadowColor: const Color(0x1A665588), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
    inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: const Color(0xFFF7F4FA), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
  );
  static ThemeData dark() => ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFAA9BEF), brightness: Brightness.dark), textTheme: GoogleFonts.nunitoSansTextTheme(ThemeData.dark().textTheme));
}
