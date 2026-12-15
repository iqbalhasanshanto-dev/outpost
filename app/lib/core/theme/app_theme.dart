import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';
import 'app_spacing.dart';

/// Central theme configuration for the Outpost application.
///
/// Implements Material 3 with Noto Sans Bengali typography, neutral clinical
/// surfaces, 400–600 weight hierarchy, and a single teal accent.
abstract final class AppTheme {
  /// Builds the light [ThemeData] configured with Outpost brand colors,
  /// Material 3 styling, and Noto Sans Bengali typography.
  static ThemeData get lightTheme {
    final baseTextTheme = GoogleFonts.notoSansBengaliTextTheme();

    final customTextTheme = baseTextTheme.copyWith(
      displayLarge: GoogleFonts.notoSansBengali(
        fontSize: 36,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
        height: 44 / 36,
      ),
      displayMedium: GoogleFonts.notoSansBengali(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
        height: 36 / 28,
      ),
      headlineLarge: GoogleFonts.notoSansBengali(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
        height: 32 / 24,
      ),
      headlineMedium: GoogleFonts.notoSansBengali(
        fontSize: 20,
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary,
        height: 28 / 20,
      ),
      titleLarge: GoogleFonts.notoSansBengali(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
        height: 28 / 20,
      ),
      titleMedium: GoogleFonts.notoSansBengali(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary,
        height: 24 / 16,
      ),
      bodyLarge: GoogleFonts.notoSansBengali(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: AppColors.textPrimary,
        height: 22 / 15,
      ),
      bodyMedium: GoogleFonts.notoSansBengali(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
        height: 20 / 14,
      ),
      bodySmall: GoogleFonts.notoSansBengali(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
        height: 16 / 12,
      ),
      labelSmall: GoogleFonts.notoSansBengali(
        fontSize: 11,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
        height: 16 / 11,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primaryTeal,
        primaryContainer: AppColors.primaryLight,
        secondary: AppColors.primaryTeal,
        secondaryContainer: AppColors.primaryLight,
        surface: AppColors.surfaceWhite,
        error: AppColors.emergencyRed,
        errorContainer: AppColors.emergencyRedLight,
        onPrimary: AppColors.surfaceWhite,
        onSurface: AppColors.textPrimary,
        outline: AppColors.outlineBorder,
      ),
      scaffoldBackgroundColor: AppColors.surfaceWhite,
      textTheme: customTextTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surfaceWhite,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.notoSansBengali(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryTeal,
          foregroundColor: AppColors.surfaceWhite,
          minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
          shape: const RoundedRectangleBorder(
            borderRadius: AppSpacing.cardBorderRadius,
          ),
          elevation: 0,
          textStyle: GoogleFonts.notoSansBengali(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surfaceWhite,
          foregroundColor: AppColors.textPrimary,
          minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
          side: const BorderSide(color: AppColors.outlineBorder),
          shape: const RoundedRectangleBorder(
            borderRadius: AppSpacing.cardBorderRadius,
          ),
          textStyle: GoogleFonts.notoSansBengali(
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.surfaceCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppSpacing.cardBorderRadius,
          side: BorderSide(color: AppColors.outlineBorder),
        ),
        margin: EdgeInsets.zero,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.surfaceBottomNav,
        selectedItemColor: AppColors.primaryTeal,
        unselectedItemColor: AppColors.textSecondary,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
      ),
    );
  }
}
