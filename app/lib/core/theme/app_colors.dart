import 'package:flutter/material.dart';

/// Outpost clinical design tokens.
///
/// Neutral clinical surfaces (`#FAFAFA` / `#FFFFFF` / `#F4F4F5`) with a single
/// brand teal accent (`#006B60`) and WHO semantic severity colors.
abstract final class AppColors {
  // --- Primary Brand Palette ---

  /// Main primary teal green used for brand identity, primary buttons, and active states.
  static const Color primaryTeal = Color(0xFF006B60);

  /// Soft primary container tint used for active selections and accent chips.
  static const Color primaryLight = Color(0xFFEEF6F5);

  /// Neutral charcoal primary text for headings, tile titles, and body copy.
  static const Color textPrimary = Color(0xFF171717);

  /// Neutral slate secondary text for subtitles, labels, and helper copy.
  static const Color textSecondary = Color(0xFF525252);

  // --- Triage Severity Palettes ---

  /// Emergency red used for critical danger alert buttons, red badges, and error states.
  static const Color emergencyRed = Color(0xFFB3261E);

  /// Light red background used for Emergency triage badge containers.
  static const Color emergencyRedLight = Color(0xFFFCE9E7);

  /// Deep amber used for "See a clinician today" triage badges and warning text.
  static const Color clinicianTodayAmber = Color(0xFF825500);

  /// Light warm amber background used for "See a clinician today" triage badges.
  static const Color clinicianTodayAmberLight = Color(0xFFFFF0D2);

  /// Forest green used for "Home care" triage badges and success confirmations.
  static const Color homeCareGreen = Color(0xFF226C39);

  /// Light mint green background used for "Home care" triage badges.
  static const Color homeCareGreenLight = Color(0xFFE7F4E9);

  // --- Surfaces & Neutral Backgrounds ---

  /// Pure white card and scaffold surface.
  static const Color surfaceWhite = Color(0xFFFFFFFF);

  /// Neutral raised surface for selection cards and tile widgets.
  static const Color surfaceCard = Color(0xFFFAFAFA);

  /// Subtle neutral surface used on secondary panels and grouped sections.
  static const Color surfaceComponent = Color(0xFFF4F4F5);

  /// Quiet neutral surface used on the bottom navigation bar.
  static const Color surfaceBottomNav = Color(0xFFFAFAFA);

  /// Subtle neutral hairline border used on cards, answer buttons, and tiles.
  static const Color outlineBorder = Color(0xFFE5E5E5);

  // --- Utility & Gesture Colors ---

  /// Gesture navigation bar pill handle color.
  static const Color gestureHandle = Color(0xFF171717);
}
