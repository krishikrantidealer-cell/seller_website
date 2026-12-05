import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTheme {
  static ThemeData get lightTheme {
    final baseTextTheme = GoogleFonts.muktaTextTheme();

    const scriptFallbacks = [
      'Noto Sans Devanagari',
      'Noto Sans Gurmukhi',
      'Noto Sans Gujarati',
      'Noto Sans Telugu',
      'Noto Sans Tamil',
      'Noto Sans',
      'sans-serif',
    ];

    return ThemeData(
      useMaterial3: true,
      fontFamily: GoogleFonts.mukta().fontFamily,
      fontFamilyFallback: scriptFallbacks,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primaryCrimson,
        primary: AppColors.primaryCrimson,
        secondary: AppColors.primaryCrimson,
        surface: AppColors.surface,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.primaryCrimson,
        selectionColor: AppColors.primaryCrimson.withValues(alpha: 0.25),
        selectionHandleColor: AppColors.primaryCrimson,
      ),
      scaffoldBackgroundColor: AppColors.background,
      textTheme: baseTextTheme.apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: AppColors.textPrimary),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.primaryCrimson, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryCrimson,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: GoogleFonts.mukta(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}
