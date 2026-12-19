import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final dark = b == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: b,
      primary: dark ? AppColors.primaryLight : AppColors.primary,
      surface: dark ? const Color(0xFF151C30) : Colors.white,
    );
    final base = ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      scaffoldBackgroundColor:
          dark ? const Color(0xFF0B1020) : const Color(0xFFF8FAFF),
      canvasColor: dark ? const Color(0xFF151C30) : Colors.white,
      // Snackbar ka text dono modes mein white (dark mode mein pehle black aata tha).
      snackBarTheme: SnackBarThemeData(
        backgroundColor:
            dark ? const Color(0xFF2A3658) : const Color(0xFF0B1B3F),
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: AppColors.primaryLight,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
    );
    return base.copyWith(
      textTheme: GoogleFonts.interTextTheme(base.textTheme),
    );
  }
}
