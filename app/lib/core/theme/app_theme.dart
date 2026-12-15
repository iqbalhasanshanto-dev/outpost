import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';

/// Central theme configuration for the Outpost application.
///
/// Implements Material 3 with locally bundled Noto Sans Bengali typography
/// (100% offline-capable on fresh installs), neutral clinical surfaces,
/// 400–600 weight hierarchy, and a single teal accent.
abstract final class AppTheme {
  static const String _fontFamily = 'NotoSansBengali';
  static const List<String> _fontFallback = ['Roboto', 'sans-serif'];

  static TextStyle _textStyle({
    required double fontSize,
    required FontWeight fontWeight,
    required Color color,
    double? height,
  }) {
    return TextStyle(
      fontFamily: _fontFamily,
      fontFamilyFallback: _fontFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }

  /// Builds the light [ThemeData] configured with Outpost brand colors,
  /// Material 3 styling, and bundled Noto Sans Bengali typography.
  static ThemeData get lightTheme {
    final customTextTheme = TextTheme(
      displayLarge: _textStyle(
        fontSize: 36,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
        height: 44 / 36,
      ),
      displayMedium: _textStyle(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
        height: 36 / 28,
      ),
      headlineLarge: _textStyle(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
        height: 32 / 24,
      ),
      headlineMedium: _textStyle(
        fontSize: 20,
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary,
        height: 28 / 20,
      ),
      titleLarge: _textStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
        height: 28 / 20,
      ),
      titleMedium: _textStyle(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary,
        height: 24 / 16,
      ),
      bodyLarge: _textStyle(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: AppColors.textPrimary,
        height: 22 / 15,
      ),
      bodyMedium: _textStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
        height: 20 / 14,
      ),
      bodySmall: _textStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
        height: 16 / 12,
      ),
      labelSmall: _textStyle(
        fontSize: 11,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
        height: 16 / 11,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: _fontFamily,
      fontFamilyFallback: _fontFallback,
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
        titleTextStyle: _textStyle(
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
          textStyle: _textStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.surfaceWhite,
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
          textStyle: _textStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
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
