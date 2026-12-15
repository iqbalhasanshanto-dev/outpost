import '../../core/constants/triage_enums.dart';
import '../entities/triage_models.dart';
import 'red_flag_engine.dart';

/// Ordered steps in the guided clinical follow-up questionnaire.
enum FollowUpStep {
  /// Step 1: How long symptoms have been present.
  duration,

  /// Step 2: Subjective symptom severity tier.
  severity,

  /// Step 3: Deterministic red-flag danger signs checklist.
  dangerSigns,
}

/// Domain helper governing follow-up step filtering and uncertainty detection.
///
/// Centralizes follow-up flow rules so widgets remain free of business logic
/// per `rules.md`.
abstract final class FollowUpFlow {
  /// Sentinel key recorded when the user selects "Yes, I am not sure" on danger signs.
  static const String unsureDangerSignKey = 'unsure_danger_signs';

  /// Symptom key representing an unspecified ("Other") symptom.
  static const String otherSymptomKey = 'other';

  /// Returns only the [RedFlagRule] items relevant to [forWhom] and [symptoms].
  static List<RedFlagRule> applicableRedFlags(
    ForWhom forWhom, {
    Set<String> symptoms = const <String>{},
  }) {
    final includePregnancy =
        forWhom == ForWhom.pregnant || symptoms.contains('pregnancy');
    return RedFlagEngine.rules
        .where(
          (rule) =>
              rule.showInChecklist &&
              (rule.applicableForWhom == null ||
                  rule.applicableForWhom == forWhom ||
                  (includePregnancy &&
                      rule.applicableForWhom == ForWhom.pregnant)),
        )
        .toList();
  }

  /// Returns `true` when input is unclear, incomplete, or the user is unsure.
  ///
  /// Per `Architecture.md` and `rules.md`, uncertainty must escalate urgency
  /// one level up and flag the case for clinician review.
  static bool isUncertainInput({
    required Set<String> symptoms,
    required FollowUpAnswers answers,
  }) {
    if (answers.dangerSigns.contains(unsureDangerSignKey)) {
      return true;
    }
    if (symptoms.isEmpty) {
      return true;
    }
    if (symptoms.length == 1 && symptoms.contains(otherSymptomKey)) {
      return true;
    }
    return false;
  }

  /// Escalates [level] by exactly one urgency tier (never downgrading).
  static TriageLevel escalateOneLevel(TriageLevel level) {
    return switch (level) {
      TriageLevel.homeCare => TriageLevel.seeClinicianToday,
      TriageLevel.seeClinicianToday => TriageLevel.emergency,
      TriageLevel.emergency => TriageLevel.emergency,
    };
  }
}
