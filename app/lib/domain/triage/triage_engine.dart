import 'package:flutter/foundation.dart';

import '../../core/constants/triage_enums.dart';
import '../../data/repositories/guideline_repository.dart';
import '../entities/triage_models.dart';
import 'follow_up_flow.dart';
import 'red_flag_engine.dart';

/// Clinical triage engine combining deterministic red flags, FTS5 WHO retrieval,
/// and uncertainty escalation.
///
/// Implements the canonical 4-layer triage pipeline (identical across Flutter,
/// Web TypeScript, and Python eval):
/// 1. Layer 1 — Deterministic Red Flags (always `emergency`, locked).
/// 2. Layer 2 — Empty Symptom Fail-Safe (`seeClinicianToday`, review required).
/// 3. Layer 3 — Base Urgency Level (`severe`/`moderate`/`3+ days`/`isYoungInfant`
///    → `seeClinicianToday`, otherwise `homeCare`).
/// 4. Layer 4 — Uncertainty Escalation (`homeCare` → `seeClinicianToday`,
///    `seeClinicianToday` → `emergency`, `needsClinicianReview = true`).
class TriageEngine {
  /// Creates a [TriageEngine] instance with an optional custom [RedFlagEngine].
  const TriageEngine({
    this.redFlagEngine = const RedFlagEngine(),
  });

  /// Deterministic red-flag safety rule engine.
  final RedFlagEngine redFlagEngine;

  /// Evaluates patient case data synchronously and determines clinical urgency.
  ///
  /// Guaranteed to never throw and never return [TriageLevel.homeCare] on error.
  TriageResult evaluate({
    required ForWhom forWhom,
    required Set<String> symptoms,
    required FollowUpAnswers answers,
  }) {
    try {
      // Layer 1: Red-flag rules run first and cannot be downgraded.
      final redFlagResult = redFlagEngine.evaluate(
        forWhom: forWhom,
        symptoms: symptoms,
        answers: answers,
      );
      if (redFlagResult != null) {
        return redFlagResult;
      }

      // Layer 2: Empty symptom inputs fail safe to clinician today.
      if (symptoms.isEmpty) {
        return const TriageResult(
          level: TriageLevel.seeClinicianToday,
          reasonBn:
              'লক্ষণ সংক্রান্ত পর্যাপ্ত তথ্য না থাকায় সুরক্ষার স্বার্থে আজই একজন স্বাস্থ্যকর্মীর পরামর্শ নেওয়ার নির্দেশ দেওয়া হচ্ছে।',
          reasonEn:
              'Incomplete symptom intake reported. As a clinical safety precaution, a same-day medical assessment is advised.',
          guidelineSource: 'WHO Primary Care Clinical Safety Guidelines',
          sectionCitation:
              'Section 1.4: Protocol for Incomplete History and Risk Mitigation',
          needsClinicianReview: true,
        );
      }

      // Layer 3: Base urgency evaluation from severity, duration, and young infant status.
      final TriageResult baseResult = _evaluateBaseLevel(
        forWhom: forWhom,
        answers: answers,
      );

      // Layer 4: Uncertainty rule: unclear/unsure input escalates one level up.
      if (FollowUpFlow.isUncertainInput(symptoms: symptoms, answers: answers)) {
        final escalatedLevel = FollowUpFlow.escalateOneLevel(baseResult.level);
        return TriageResult(
          level: escalatedLevel,
          reasonBn: escalatedLevel == TriageLevel.emergency
              ? 'লক্ষণ বা বিপদচিহ্ন সম্পর্কে অনিশ্চয়তা থাকায় সর্বোচ্চ সতর্কতা হিসেবে অবিলম্বে জরুরি স্বাস্থ্যকেন্দ্রে যাওয়ার পরামর্শ দেওয়া হচ্ছে।'
              : 'লক্ষণ বা বিপদচিহ্ন সম্পর্কে নিশ্চিত না হওয়ায় সুরক্ষার স্বার্থে আজই একজন স্বাস্থ্যকর্মীকে দেখানোর পরামর্শ দেওয়া হচ্ছে।',
          reasonEn: escalatedLevel == TriageLevel.emergency
              ? 'Because danger signs are uncertain on top of moderate/severe or prolonged symptoms, urgency is escalated to emergency care.'
              : 'Input is unclear or marked unsure; urgency is escalated one level up for clinician review today.',
          guidelineSource: baseResult.guidelineSource,
          sectionCitation:
              '${baseResult.sectionCitation} (Uncertainty Escalation)',
          selfCareSteps: escalatedLevel == TriageLevel.homeCare
              ? baseResult.selfCareSteps
              : const <String>[
                  'রোগীকে বিশ্রামে রাখুন এবং নিয়মিত পর্যবেক্ষণ করুন।',
                  'আজকের মধ্যেই নিকটস্থ স্বাস্থ্যকেন্দ্রে যোগাযোগ করুন।',
                ],
          selfCareStepsEn: escalatedLevel == TriageLevel.homeCare
              ? baseResult.selfCareStepsEn
              : const <String>[
                  'Keep the patient resting and monitor symptoms closely.',
                  'Contact or visit the nearest health facility today.',
                ],
          needsClinicianReview: true,
        );
      }

      return baseResult;
    } on Object catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint(
          '[TriageEngine.evaluate] Fail-safe triggered: $error\n$stackTrace',
        );
      }
      return const TriageResult(
        level: TriageLevel.seeClinicianToday,
        reasonBn:
            'অভ্যন্তরীণ মূল্যায়নে অনিশ্চয়তা দেখা দেওয়ায় নিরাপদ সতর্কতা হিসেবে আজই স্বাস্থ্যকেন্দ্রে যোগাযোগের পরামর্শ দেওয়া হচ্ছে।',
        reasonEn:
            'System fail-safe triggered due to evaluation uncertainty. Please seek clinical assessment today.',
        guidelineSource: 'WHO Primary Care Clinical Safety Protocol',
        sectionCitation: 'Section: Fail-Safe Uncertainty Escalation',
        needsClinicianReview: true,
      );
    }
  }

  /// Evaluates patient case data and enriches non-red-flag outcomes with
  /// offline SQLite FTS5 WHO guideline citations via [guidelineRepository].
  ///
  /// Red-flag emergencies from [RedFlagEngine] are never downgraded.
  Future<TriageResult> evaluateWithGuidelines({
    required ForWhom forWhom,
    required Set<String> symptoms,
    required FollowUpAnswers answers,
    GuidelineRepository? guidelineRepository,
  }) async {
    try {
      final redFlagResult = redFlagEngine.evaluate(
        forWhom: forWhom,
        symptoms: symptoms,
        answers: answers,
      );
      if (redFlagResult != null) {
        return redFlagResult;
      }

      final baseEvaluated = evaluate(
        forWhom: forWhom,
        symptoms: symptoms,
        answers: answers,
      );

      if (guidelineRepository == null || symptoms.isEmpty) {
        return baseEvaluated;
      }

      final retrieval = await guidelineRepository.searchForSymptoms(
        forWhom: forWhom,
        symptoms: symptoms,
        dangerSigns: answers.dangerSigns,
        limit: 1,
      );

      final enriched = retrieval.fold<TriageResult>(
        onSuccess: (chunks) {
          if (chunks.isEmpty) return baseEvaluated;
          final topChunk = chunks.first;
          return TriageResult(
            level: baseEvaluated.level,
            reasonBn: baseEvaluated.reasonBn,
            reasonEn: baseEvaluated.reasonEn,
            guidelineSource: topChunk.source,
            sectionCitation: topChunk.section,
            guidelinePassage: topChunk.chunkText,
            selfCareSteps: baseEvaluated.selfCareSteps,
            selfCareStepsEn: baseEvaluated.selfCareStepsEn,
            needsClinicianReview: baseEvaluated.needsClinicianReview,
          );
        },
        onFailure: (_) => baseEvaluated,
      );
      return enriched;
    } on Object catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint(
          '[TriageEngine.evaluateWithGuidelines] Fail-safe triggered: $error\n$stackTrace',
        );
      }
      return const TriageResult(
        level: TriageLevel.seeClinicianToday,
        reasonBn:
            'অভ্যন্তরীণ মূল্যায়নে অনিশ্চয়তা দেখা দেওয়ায় নিরাপদ সতর্কতা হিসেবে আজই স্বাস্থ্যকেন্দ্রে যোগাযোগের পরামর্শ দেওয়া হচ্ছে।',
        reasonEn:
            'System fail-safe triggered due to evaluation uncertainty. Please seek clinical assessment today.',
        guidelineSource: 'WHO Primary Care Clinical Safety Protocol',
        sectionCitation: 'Section: Fail-Safe Uncertainty Escalation',
        needsClinicianReview: true,
      );
    }
  }

  TriageResult _evaluateBaseLevel({
    required ForWhom forWhom,
    required FollowUpAnswers answers,
  }) {
    final isSevere = answers.severity == SymptomSeverity.severe;
    final isModerate = answers.severity == SymptomSeverity.moderate;
    final isProlonged = answers.duration == SymptomDuration.threePlusDays;
    final isYoungInfant = forWhom == ForWhom.child && answers.isYoungInfant;

    if (isSevere || isModerate || isProlonged || isYoungInfant) {
      return TriageResult(
        level: TriageLevel.seeClinicianToday,
        reasonBn: isYoungInfant
            ? '২ মাসের কম বয়সী শিশুর যেকোনো লক্ষণের জন্য আজই চিকিৎসকের সরাসরি পরীক্ষা আবশ্যক।'
            : forWhom == ForWhom.pregnant
                ? 'গর্ভাবস্থায় মাঝারি, তীব্র বা দীর্ঘস্থায়ী শারীরিক সমস্যা দেখা দেওয়ায় আজই স্বাস্থ্যকেন্দ্রে ডাক্তার দেখানো আবশ্যক।'
                : forWhom == ForWhom.child
                    ? 'শিশুর মাঝারি, তীব্র বা দীর্ঘস্থায়ী লক্ষণের জন্য আজই স্বাস্থ্যকেন্দ্রে পরীক্ষা করানো প্রয়োজন।'
                    : 'লক্ষণগুলো মাঝারি, তীব্র বা ৩ দিনের বেশি স্থায়ী হওয়ায় আজই একজন যোগ্য চিকিৎসকের পরামর্শ নেওয়া প্রয়োজন।',
        reasonEn: isYoungInfant
            ? 'Young infants under 2 months require same-day clinical evaluation even for minor symptoms.'
            : forWhom == ForWhom.pregnant
                ? 'Maternal symptoms with moderate/severe intensity or persistence require clinician evaluation today.'
                : forWhom == ForWhom.child
                    ? 'Pediatric symptoms with moderate/severe intensity or persistence require clinical review today.'
                    : 'Moderate, severe, or persistent symptoms (3+ days) require same-day clinical assessment.',
        guidelineSource: forWhom == ForWhom.child
            ? 'WHO Pocket Book of Hospital Care for Children / IMCI'
            : forWhom == ForWhom.pregnant
                ? 'WHO Managing Complications in Pregnancy and Childbirth (MCPC)'
                : 'WHO Primary Health Care Guidelines (Clinical Urgency Assessment)',
        sectionCitation: isYoungInfant
            ? 'Young Infant Protocol (0–2 Months): Same-Day Clinical Assessment'
            : forWhom == ForWhom.child
                ? 'Chapter 3: Assessment and Referral of Sick Child'
                : forWhom == ForWhom.pregnant
                    ? 'Section S-2: Non-Emergency Maternal Referrals'
                    : 'Module 2: Secondary Risk Stratification in Primary Care',
        selfCareSteps: const [
          'রোগীকে বিশ্রামে রাখুন এবং নিয়মিত পর্যবেক্ষণ করুন।',
          'পর্যাপ্ত নিরাপদ পানি ও তরল খাবার পান করান।',
          'আজকের মধ্যেই নিকটস্থ কমিউনিটি ক্লিনিক বা স্বাস্থ্য কমপ্লেক্সে যোগাযোগ করুন।',
        ],
        selfCareStepsEn: const [
          'Rest and monitor symptoms closely.',
          'Drink plenty of safe water and fluids.',
          'Visit the nearest community clinic or health complex today.',
        ],
        needsClinicianReview: true,
      );
    }

    return const TriageResult(
      level: TriageLevel.homeCare,
      reasonBn:
          'লক্ষণগুলো মৃদু এবং কোনো বিপদচিহ্ন নেই। বাড়িতে পর্যাপ্ত বিশ্রাম ও তরল খাবার গ্রহণের মাধ্যমে যত্ন নেওয়া নিরাপদ।',
      reasonEn:
          'Symptoms are mild and short in duration with zero danger signs. Supportive home care and monitoring are appropriate.',
      guidelineSource:
          'WHO Integrated Primary Care Guidance / Home Care Principles',
      sectionCitation:
          'Section 6: Supportive Self-Care and Patient Monitoring',
      selfCareSteps: [
        'পর্যাপ্ত বিশুদ্ধ খাবার পানি, পুষ্টিকর তরল ও স্বাভাবিক খাবার গ্রহণ করুন।',
        'পর্যাপ্ত বিশ্রাম নিন এবং শরীরকে চাপমুক্ত রাখুন।',
        'শিশুর ক্ষেত্রে বুকের দুধ বা স্বাভাবিক খাবার নিয়মিত দেওয়া চালিয়ে যান।',
        'যদি কোনো বিপদচিহ্ন (যেমন তীব্র শ্বাসকষ্ট, অতিরিক্ত দুর্বলতা বা জ্বর বৃদ্ধি) দেখা দেয়, তবে অবিলম্বে স্বাস্থ্যকেন্দ্রে যান।',
      ],
      selfCareStepsEn: [
        'Drink plenty of clean water, safe fluids, and eat normal nutritious meals.',
        'Get adequate rest and avoid physical exertion.',
        'For children, continue breastfeeding or regular feeding.',
        'Seek medical care immediately if any danger signs appear (such as trouble breathing, severe weakness, or rising fever).',
      ],
      needsClinicianReview: false,
    );
  }
}
