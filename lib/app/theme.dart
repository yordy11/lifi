import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const background    = Color(0xFF0A0E1A);
  static const surface       = Color(0xFF141B2D);
  static const surfaceVar    = Color(0xFF1E2840);
  static const card          = Color(0xFF1A2236);
  static const primary       = Color(0xFF00D4FF);
  static const primaryDark   = Color(0xFF0099CC);
  static const secondary     = Color(0xFF7C3AED);
  static const accent        = Color(0xFF00FF94);
  static const connected     = Color(0xFF00E676);
  static const disconnected  = Color(0xFFFF5252);
  static const warning       = Color(0xFFFFAB40);
  static const textPrimary   = Color(0xFFE8EAF0);
  static const textSecondary = Color(0xFF8892A0);
  static const textHint      = Color(0xFF4A5568);
  static const sentBubble    = Color(0xFF1A3A5C);
  static const receivedBubble= Color(0xFF1E2840);
  static const divider       = Color(0xFF2A3A52);
}

class AppTheme {
  static ThemeData get dark => ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.background,
    primaryColor: AppColors.primary,
    colorScheme: const ColorScheme.dark(
      primary:    AppColors.primary,
      secondary:  AppColors.secondary,
      surface:    AppColors.surface,
      error:      AppColors.disconnected,
      onPrimary:  AppColors.background,
      onSecondary:Colors.white,
      onSurface:  AppColors.textPrimary,
    ),
    textTheme: GoogleFonts.spaceGroteskTextTheme(ThemeData.dark().textTheme).apply(
      bodyColor:    AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.surface,
      elevation: 0,
      centerTitle: true,
      iconTheme: IconThemeData(color: AppColors.primary),
      titleTextStyle: TextStyle(
        color: AppColors.textPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
    ),
    cardTheme: const CardTheme(
      color: AppColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceVar,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      hintStyle: const TextStyle(color: AppColors.textHint),
    ),
    dividerColor: AppColors.divider,
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.surface,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: AppColors.textHint,
      type: BottomNavigationBarType.fixed,
      elevation: 0,
    ),
    useMaterial3: true,
  );

  static ThemeData get light => ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: const Color(0xFFF0F4FF),
    primaryColor: AppColors.primary,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    ),
    textTheme: GoogleFonts.spaceGroteskTextTheme(ThemeData.light().textTheme),
    useMaterial3: true,
  );
}
