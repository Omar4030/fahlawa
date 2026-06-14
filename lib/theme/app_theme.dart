import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const Color primary = Color(0xFFFF6B00);     // Bright orange
  static const Color primaryLight = Color(0xFFFF9A3C);
  static const Color accent = Color(0xFFFFD700);      // Golden yellow
  static const Color blue = Color(0xFF1E90FF);
  static const Color blueLight = Color(0xFF5AB4FF);
  static const Color background = Color(0xFFFFF8F0);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color textDark = Color(0xFF1A1A2E);
  static const Color textMedium = Color(0xFF555577);
  static const Color success = Color(0xFF4CAF50);
  static const Color error = Color(0xFFE53935);
}

class AppTheme {
  static ThemeData get theme => ThemeData(
        textTheme: GoogleFonts.cairoTextTheme(),
        colorScheme: const ColorScheme.light(
          primary: AppColors.primary,
          secondary: AppColors.accent,
          surface: AppColors.cardBg,
        ),
        scaffoldBackgroundColor: AppColors.background,
        useMaterial3: true,
      );
}
