import '../core/constants/triage_enums.dart';

/// Strongly typed localization string repository for Outpost Phase 1.
///
/// Contains comprehensive Bangla and English translations for all screens.
/// Guarantees compile-time safety and prevents hardcoding user-facing strings.
class AppStrings {
  const AppStrings._({
    required this.appName,
    required this.appTagline,
    required this.appOneLineTagline,
    required this.chooseLanguageTitle,
    required this.continueInBangla,
    required this.continueInEnglish,
    required this.securityNotice,
    required this.conceptDisclaimer,
    required this.offlineStatusBanner,
    required this.navHome,
    required this.navHistory,
    required this.navSettings,
    required this.btnNext,
    required this.btnBack,
    required this.btnCallEmergency,
    required this.btnFindFacility,
    required this.startNewCheck,
    required this.emergencyCallSheetTitle,
    required this.emergencyCallSheetNotice,
    required this.emergencyCallConfirm,
    required this.emergencyCallDismiss,
    required this.whoNeedsCareTitle,
    required this.whoNeedsCareSubtitle,
    required this.forMyself,
    required this.forChild,
    required this.forPregnant,
    required this.privacyReassurance,
    required this.privacySub,
    required this.symptomsTitle,
    required this.symptomsSubtitle,
    required this.symptomFever,
    required this.symptomCoughBreathing,
    required this.symptomChestPain,
    required this.symptomBleeding,
    required this.symptomStomach,
    required this.symptomHeadache,
    required this.symptomVomitingDiarrhea,
    required this.symptomPregnancy,
    required this.symptomInjury,
    required this.symptomRash,
    required this.symptomDizziness,
    required this.symptomOther,
    required this.followUpTitle,
    required this.followUpSubtitle,
    required this.howLongHappening,
    required this.durationToday,
    required this.durationOneToTwo,
    required this.durationThreePlus,
    required this.howSevereFeels,
    required this.severityMild,
    required this.severityModerate,
    required this.severitySevere,
    required this.areDangerSignsPresent,
    required this.dangerSignsGuidance,
    required this.dangerSignUnsureOption,
    required this.dangerSignNoneOption,
    required this.answerYes,
    required this.answerNo,
    required this.answerUnsure,
    required this.triageResultTitle,
    required this.triageEmergency,
    required this.triageSeeClinicianToday,
    required this.triageHomeCare,
    required this.nextStepHeading,
    required this.emergencyActionTitle,
    required this.emergencyActionSubtitle,
    required this.clinicianTodayActionTitle,
    required this.clinicianTodayActionSubtitle,
    required this.homeCareActionTitle,
    required this.homeCareActionSubtitle,
    required this.reasonHeading,
    required this.guidelineSourceHeading,
    required this.selfCareStepsHeading,
    required this.warningSignsWatchHeading,
    required this.triageDisclaimer,
    required this.facilityTitle,
    required this.facilitySubtitle,
    required this.offlineMapPreview,
    required this.facilityDistance,
    required this.facilityTypeHospital,
    required this.facilityTypeClinic,
    required this.facilityTypePharmacy,
    required this.statusOpenNow,
    required this.statusClosed,
    required this.callFacility,
    required this.offlineBadge,
    required this.historyTitle,
    required this.historySubtitle,
    required this.syncNowLabel,
    required this.syncStatusPending,
    required this.syncStatusSynced,
    required this.syncStatusFailed,
    required this.needsReviewBadge,
    required this.noCasesTitle,
    required this.noCasesSubtitle,
    required this.historyErrorMessage,
    required this.onlineStatusBanner,
    required this.syncingLabel,
    required this.savedWillSyncMessage,
    required this.syncCompleteNoPending,
    required this.clinicianNotePrefix,
    required this.clinicianDecisionConfirmed,
    required this.clinicianDecisionOverridden,
    required this.clinicianReviewHeading,
    required this.caseDetailTitle,
    required this.symptomsLabel,
    required this.redFlagsLabel,
    required this.closeLabel,
    required this.voiceTapToSpeak,
    required this.voiceListeningLabel,
    required this.voiceFallbackTitle,
    required this.voiceFallbackSubtitle,
    required this.selectAtLeastOneSymptom,
    required this.aiExplanationHeading,
    required this.aiExplanationLoading,
    required this.filterAll,
    required this.filterHospitalClinic,
    required this.filterPharmacy,
    required this.minutesShort,
    required this.settingsTitle,
    required this.settingsSubtitle,
    required this.languageSectionTitle,
    required this.offlineDataSectionTitle,
    required this.readyOfflineBadge,
    required this.backendUrlSectionTitle,
    required this.backendUrlHint,
    required this.saveUrlButton,
    required this.urlSavedNotice,
    required this.syncSectionTitle,
    required this.emergencyDialerLaunchedNotice,
    required this.voiceNoMatchNotice,
    required this.liveGpsMapLabel,
    required this.timelineHeading,
    required this.timelineDoNowLabel,
    required this.timelineMonitorLabel,
    required this.timelineEscalateLabel,
    required this.emergencyDoNowText,
    required this.emergencyMonitorText,
    required this.emergencyEscalateText,
    required this.clinicianDoNowText,
    required this.clinicianMonitorText,
    required this.clinicianEscalateText,
    required this.homeCareDoNowText,
    required this.homeCareMonitorText,
    required this.homeCareEscalateText,
    required this.transparencyTitle,
    required this.transparencySymptomsLabel,
    required this.transparencyDangerSignsLabel,
    required this.transparencyNoneReported,
    required this.transparencyRuleEngineLabel,
    required this.transparencyRuleLocked,
    required this.transparencyRuleNoRedFlag,
    required this.transparencyEscalationLabel,
    required this.transparencyEscalatedYes,
    required this.transparencyEscalatedNo,
    required this.emergencyPharmacyWarning,
    required this.directionsTooltip,
    required this.directionsUnavailableNotice,
    required this.homeCareWarningWatchText,
    required this.locationOffNotice,
    required this.openLocationSettingsLabel,
    required this.locationPermissionDeniedNotice,
    required this.locatingGpsLabel,
  });

  final String appName;
  final String appTagline;
  final String appOneLineTagline;
  final String chooseLanguageTitle;
  final String continueInBangla;
  final String continueInEnglish;
  final String securityNotice;
  final String conceptDisclaimer;
  final String offlineStatusBanner;
  final String navHome;
  final String navHistory;
  final String navSettings;
  final String btnNext;
  final String btnBack;
  final String btnCallEmergency;
  final String btnFindFacility;
  final String startNewCheck;
  final String emergencyCallSheetTitle;
  final String emergencyCallSheetNotice;
  final String emergencyCallConfirm;
  final String emergencyCallDismiss;
  final String whoNeedsCareTitle;
  final String whoNeedsCareSubtitle;
  final String forMyself;
  final String forChild;
  final String forPregnant;
  final String privacyReassurance;
  final String privacySub;
  final String symptomsTitle;
  final String symptomsSubtitle;
  final String symptomFever;
  final String symptomCoughBreathing;
  final String symptomChestPain;
  final String symptomBleeding;
  final String symptomStomach;
  final String symptomHeadache;
  final String symptomVomitingDiarrhea;
  final String symptomPregnancy;
  final String symptomInjury;
  final String symptomRash;
  final String symptomDizziness;
  final String symptomOther;
  final String followUpTitle;
  final String followUpSubtitle;
  final String howLongHappening;
  final String durationToday;
  final String durationOneToTwo;
  final String durationThreePlus;
  final String howSevereFeels;
  final String severityMild;
  final String severityModerate;
  final String severitySevere;
  final String areDangerSignsPresent;
  final String dangerSignsGuidance;
  final String dangerSignUnsureOption;
  final String dangerSignNoneOption;
  final String answerYes;
  final String answerNo;
  final String answerUnsure;
  final String triageResultTitle;
  final String triageEmergency;
  final String triageSeeClinicianToday;
  final String triageHomeCare;
  final String nextStepHeading;
  final String emergencyActionTitle;
  final String emergencyActionSubtitle;
  final String clinicianTodayActionTitle;
  final String clinicianTodayActionSubtitle;
  final String homeCareActionTitle;
  final String homeCareActionSubtitle;
  final String reasonHeading;
  final String guidelineSourceHeading;
  final String selfCareStepsHeading;
  final String warningSignsWatchHeading;
  final String triageDisclaimer;
  final String facilityTitle;
  final String facilitySubtitle;
  final String offlineMapPreview;
  final String facilityDistance;
  final String facilityTypeHospital;
  final String facilityTypeClinic;
  final String facilityTypePharmacy;
  final String statusOpenNow;
  final String statusClosed;
  final String callFacility;
  final String offlineBadge;
  final String historyTitle;
  final String historySubtitle;
  final String syncNowLabel;
  final String syncStatusPending;
  final String syncStatusSynced;
  final String syncStatusFailed;
  final String needsReviewBadge;
  final String noCasesTitle;
  final String noCasesSubtitle;
  final String historyErrorMessage;
  final String onlineStatusBanner;
  final String syncingLabel;
  final String savedWillSyncMessage;
  final String syncCompleteNoPending;
  final String clinicianNotePrefix;
  final String clinicianDecisionConfirmed;
  final String clinicianDecisionOverridden;
  final String clinicianReviewHeading;
  final String caseDetailTitle;
  final String symptomsLabel;
  final String redFlagsLabel;
  final String closeLabel;
  final String voiceTapToSpeak;
  final String voiceListeningLabel;
  final String voiceFallbackTitle;
  final String voiceFallbackSubtitle;
  final String selectAtLeastOneSymptom;
  final String aiExplanationHeading;
  final String aiExplanationLoading;
  final String filterAll;
  final String filterHospitalClinic;
  final String filterPharmacy;
  final String minutesShort;
  final String settingsTitle;
  final String settingsSubtitle;
  final String languageSectionTitle;
  final String offlineDataSectionTitle;
  final String readyOfflineBadge;
  final String backendUrlSectionTitle;
  final String backendUrlHint;
  final String saveUrlButton;
  final String urlSavedNotice;
  final String syncSectionTitle;
  final String emergencyDialerLaunchedNotice;
  final String voiceNoMatchNotice;
  final String liveGpsMapLabel;
  final String timelineHeading;
  final String timelineDoNowLabel;
  final String timelineMonitorLabel;
  final String timelineEscalateLabel;
  final String emergencyDoNowText;
  final String emergencyMonitorText;
  final String emergencyEscalateText;
  final String clinicianDoNowText;
  final String clinicianMonitorText;
  final String clinicianEscalateText;
  final String homeCareDoNowText;
  final String homeCareMonitorText;
  final String homeCareEscalateText;
  final String transparencyTitle;
  final String transparencySymptomsLabel;
  final String transparencyDangerSignsLabel;
  final String transparencyNoneReported;
  final String transparencyRuleEngineLabel;
  final String transparencyRuleLocked;
  final String transparencyRuleNoRedFlag;
  final String transparencyEscalationLabel;
  final String transparencyEscalatedYes;
  final String transparencyEscalatedNo;
  final String emergencyPharmacyWarning;
  final String directionsTooltip;
  final String directionsUnavailableNotice;
  final String homeCareWarningWatchText;
  final String locationOffNotice;
  final String openLocationSettingsLabel;
  final String locationPermissionDeniedNotice;
  final String locatingGpsLabel;

  /// Returns a localized display label for a symptom card ID.
  String symptomLabel(String id) {
    return switch (id) {
      'fever' => symptomFever,
      'breathing' || 'cough' => symptomCoughBreathing,
      'chest_pain' => symptomChestPain,
      'bleeding' => symptomBleeding,
      'stomach' => symptomStomach,
      'headache' => symptomHeadache,
      'diarrhea' || 'vomiting_diarrhea' => symptomVomitingDiarrhea,
      'pregnancy' => symptomPregnancy,
      'injury' => symptomInjury,
      'rash' => symptomRash,
      'dizziness' => symptomDizziness,
      'other' => symptomOther,
      _ => id.replaceAll('_', ' '),
    };
  }

  /// Returns a localized display label for a deterministic danger-sign ID.
  String dangerSignLabel(String id) {
    final isBn = this == bangla;
    return switch (id) {
      'chest_pain_or_pressure' =>
        isBn ? 'বুকে তীব্র ব্যথা বা চাপ' : 'Severe chest pain or pressure',
      'severe_difficulty_breathing' =>
        isBn ? 'তীব্র শ্বাসকষ্ট' : 'Severe difficulty breathing',
      'uncontrolled_bleeding' =>
        isBn ? 'অনিয়ন্ত্রিত রক্তক্ষরণ' : 'Uncontrolled bleeding',
      'convulsions_or_unconscious' =>
        isBn ? 'খিঁচুনি বা অজ্ঞান হওয়া' : 'Convulsions or unconsciousness',
      'fever_with_stiff_neck_or_confusion' => isBn
          ? 'জ্বরের সাথে ঘাড় শক্ত বা বিভ্রান্তি'
          : 'Fever with stiff neck or confusion',
      'unable_to_drink_or_breastfeed' => isBn
          ? 'পানি বা বুকের দুধ খেতে অক্ষমতা'
          : 'Unable to drink or breastfeed',
      'vomiting_everything' =>
        isBn ? 'সবকিছু বমি করে দেওয়া' : 'Vomiting everything',
      'pregnancy_severe_abdominal_pain_or_bleeding' => isBn
          ? 'গর্ভকালীন তীব্র পেটব্যথা বা রক্তক্ষরণ'
          : 'Pregnancy severe abdominal pain or bleeding',
      'pregnancy_headache_blurred_vision' => isBn
          ? 'গর্ভকালীন তীব্র মাথাব্যথা বা ঝাপসা দৃষ্টি'
          : 'Pregnancy severe headache or blurred vision',
      'unsure_danger_signs' => dangerSignUnsureOption,
      _ => id.replaceAll('_', ' '),
    };
  }

  /// Returns localized snackbar text when tapping Call on a facility.
  String callingFacilityNotice(String name, String phone) {
    return this == bangla
        ? '$name ($phone)-এ কল করার জন্য ডায়ালার প্রস্তুত'
        : 'Ready to call $name ($phone)';
  }

  /// Returns localized count of seeded WHO guideline passages.
  String guidelineChunksCountLabel(int count) {
    return this == bangla
        ? '$countটি ডব্লিউএইচও নির্দেশিকা প্যাসেজ'
        : '$count WHO guideline passages';
  }

  /// Returns localized count of cached offline facilities.
  String cachedClinicsCountLabel(int count) {
    return this == bangla
        ? '$countটি সংরক্ষিত চিকিৎসাকেন্দ্র'
        : '$count cached health facilities';
  }

  /// Returns localized confirmation when voice input matches [count] symptom(s).
  String voiceMatchedNotice(int count) {
    return this == bangla
        ? 'কণ্ঠ থেকে $countটি লক্ষণ শনাক্ত হয়েছে — নিচে নিশ্চিত করুন'
        : 'Matched $count symptom(s) from voice — confirm below';
  }

  /// Returns localized summary after a successful `/sync` round-trip.
  String syncedCasesMessage(int uploaded, int decisions) {
    if (uploaded == 0 && decisions == 0) {
      return syncCompleteNoPending;
    }
    return this == bangla
        ? '$uploadedটি কেস সিঙ্ক হয়েছে এবং $decisionsটি মন্তব্য আপডেট হয়েছে'
        : 'Synced $uploaded case(s), $decisions review update(s)';
  }

  /// Returns localized count of cases awaiting sync.
  String pendingCasesLabel(int count) {
    return this == bangla
        ? '$countটি কেস সিঙ্কের অপেক্ষায়'
        : '$count case(s) waiting to sync';
  }

  /// Returns localized progress text (e.g. "Question 1 of 3").
  String questionProgress(int current, int total) {
    return this == bangla
        ? '$current / $total নম্বর প্রশ্ন'
        : 'Question $current of $total';
  }

  /// Bangla (bn) translation map.
  static const AppStrings bangla = AppStrings._(
    appName: 'outpost',
    appTagline: 'নেটওয়ার্ক ছাড়াও, পাশে আছি',
    appOneLineTagline: 'সমস্যা কতটা জরুরি এবং এরপর কী করবেন?',
    chooseLanguageTitle: 'ভাষা বেছে নিন · Choose language',
    continueInBangla: 'বাংলায় শুরু করুন',
    continueInEnglish: 'English-এ এগিয়ে যান',
    securityNotice: 'নিরাপদে সংরক্ষিত • ইন্টারনেট লাগে না',
    conceptDisclaimer: 'ক্লিকযোগ্য কনসেপ্ট · চিকিৎসার চূড়ান্ত নির্দেশ নয়',
    offlineStatusBanner: 'অফলাইন • স্থানীয় সুরক্ষা নিয়ম সক্রিয়',
    navHome: 'শুরু',
    navHistory: 'ইতিহাস',
    navSettings: 'সেটিংস',
    btnNext: 'পরবর্তী',
    btnBack: 'পেছনে',
    btnCallEmergency: 'জরুরি কল (৯৯৯)',
    btnFindFacility: 'নিকটস্থ স্বাস্থ্যকেন্দ্র',
    startNewCheck: 'নতুন মূল্যায়ন শুরু করুন',
    emergencyCallSheetTitle: 'জাতীয় জরুরি সেবা (৯৯৯)',
    emergencyCallSheetNotice:
        'প্রোটোটাইপ ডায়ালারে ৯৯৯ প্রস্তুত করবে, স্বয়ংক্রিয় কোনো কল করবে না।',
    emergencyCallConfirm: 'ডায়ালার চালু করুন (৯৯৯)',
    emergencyCallDismiss: 'বাতিল',
    whoNeedsCareTitle: 'কার জন্য সাহায্য চান?',
    whoNeedsCareSubtitle: 'একটি বেছে নিয়ে এগিয়ে যান',
    forMyself: 'আমি',
    forChild: 'আমার শিশু',
    forPregnant: 'গর্ভবতী মা',
    privacyReassurance: 'আপনার তথ্য এই ফোনেই থাকে',
    privacySub: 'ফোনেই সংরক্ষিত। প্রয়োজনে পরে সিঙ্ক করতে পারবেন।',
    symptomsTitle: 'কী সমস্যা হচ্ছে?',
    symptomsSubtitle: 'প্রধান লক্ষণগুলো নির্বাচন করুন',
    symptomFever: 'জ্বর',
    symptomCoughBreathing: 'কাশি বা শ্বাসকষ্ট',
    symptomChestPain: 'বুকে তীব্র ব্যথা',
    symptomBleeding: 'রক্তক্ষরণ',
    symptomStomach: 'পেটে তীব্র ব্যথা',
    symptomHeadache: 'তীব্র মাথা ব্যথা',
    symptomVomitingDiarrhea: 'বমি বা পাতলা পায়খানা',
    symptomPregnancy: 'গর্ভকালীন সমস্যা',
    symptomInjury: 'আঘাত',
    symptomRash: 'ত্বকে ফুসকুড়ি',
    symptomDizziness: 'মাথা ঘোরা বা অজ্ঞান হওয়া',
    symptomOther: 'অন্যান্য লক্ষণ',
    followUpTitle: 'জরুরি প্রশ্নাবলী',
    followUpSubtitle: 'সঠিক সিদ্ধান্তের জন্য ৩টি প্রশ্নের উত্তর দিন',
    howLongHappening: 'কত দিন ধরে হচ্ছে?',
    durationToday: 'আজ শুরু হয়েছে',
    durationOneToTwo: '১–২ দিন',
    durationThreePlus: '৩ দিন বা বেশি',
    howSevereFeels: 'সমস্যা কতটা তীব্র?',
    severityMild: 'মৃদু',
    severityModerate: 'মাঝারি',
    severitySevere: 'তীব্র',
    areDangerSignsPresent: 'বিপদের কোনো লক্ষণ আছে?',
    dangerSignsGuidance: 'নিশ্চিত না হলে “হ্যাঁ, নিশ্চিত নই” বেছে নিন',
    dangerSignUnsureOption: 'হ্যাঁ, নিশ্চিত নই',
    dangerSignNoneOption: 'না, এর কোনটিই নয়',
    answerYes: 'হ্যাঁ',
    answerNo: 'না',
    answerUnsure: 'নিশ্চিত নই',
    triageResultTitle: 'ফলাফল',
    triageEmergency: 'জরুরি · Emergency',
    triageSeeClinicianToday: 'আজই ডাক্তার দেখান · See clinician today',
    triageHomeCare: 'বাড়িতে যত্ন · Home care',
    nextStepHeading: 'আপনার করণীয়',
    emergencyActionTitle: 'এখনই হাসপাতালে যান',
    emergencyActionSubtitle: 'সম্ভব হলে কাউকে সঙ্গে নিন।',
    clinicianTodayActionTitle: 'আজই চিকিৎসক দেখান',
    clinicianTodayActionSubtitle: 'বিশ্রাম নিন। সম্ভব হলে কাউকে সঙ্গে নিন।',
    homeCareActionTitle: 'এখন ঘরেই যত্ন নিন',
    homeCareActionSubtitle:
        'বিশ্রাম নিন এবং পর্যাপ্ত তরল পান করুন। সমস্যা বাড়লে স্বাস্থ্যকেন্দ্রে যান।',
    reasonHeading: 'কারণ ও ক্লিনিক্যাল মূল্যায়ন',
    guidelineSourceHeading: 'নির্দেশিকা সূত্র ও অধ্যায়',
    selfCareStepsHeading: 'যত্ন ও সতর্কতা',
    warningSignsWatchHeading: 'যেসব বিপদচিহ্ন লক্ষ্য রাখবেন',
    triageDisclaimer:
        'এটি ডব্লিউএইচও (WHO) নির্দেশিকা অনুযায়ী কাল্পনিক কেস-পরীক্ষিত প্রাথমিক প্রোটোটাইপ, কোনো চূড়ান্ত রোগ নির্ণয় নয়। গুরুতর সমস্যায় তাৎক্ষণিক জরুরি চিকিৎসা নিন।',
    facilityTitle: 'কাছের চিকিৎসাকেন্দ্র',
    facilitySubtitle: 'এই অঞ্চলের জন্য অফলাইনে সংরক্ষিত স্বাস্থ্যকেন্দ্রের তালিকা',
    offlineMapPreview: 'মান্দা, নওগাঁ • অফলাইন ম্যাপ প্রাকদর্শন',
    facilityDistance: 'দূরত্ব',
    facilityTypeHospital: 'উপজেলা স্বাস্থ্য কমপ্লেক্স',
    facilityTypeClinic: 'কমিউনিটি ক্লিনিক',
    facilityTypePharmacy: 'ফার্মেসি · জরুরি সেবা নয়',
    statusOpenNow: 'খোলা আছে',
    statusClosed: 'আপাতত বন্ধ',
    callFacility: 'কল',
    offlineBadge: 'অফলাইন • ইন্টারনেট প্রয়োজন নেই',
    historyTitle: 'রোগীর ইতিহাস',
    historySubtitle: 'অফলাইনে সংরক্ষিত মূল্যায়ন ও সিঙ্ক অবস্থা',
    syncNowLabel: 'এখনই সিঙ্ক করুন',
    syncStatusPending: 'সিঙ্ক বাকি',
    syncStatusSynced: 'সিঙ্ক সম্পন্ন',
    syncStatusFailed: 'সিঙ্ক ব্যর্থ',
    needsReviewBadge: 'চিকিৎসকের পর্যালোচনা প্রয়োজন',
    noCasesTitle: 'এখনো কোনো মূল্যায়ন সংরক্ষিত নেই',
    noCasesSubtitle: 'সম্পন্ন হওয়া প্রতিটি ট্রায়াজ অফলাইনে এখানে সংরক্ষিত হবে।',
    historyErrorMessage: 'ইতিহাস লোড করা যায়নি। পুনরায় চেষ্টা করুন।',
    onlineStatusBanner: 'অনলাইন • সিঙ্কের জন্য প্রস্তুত',
    syncingLabel: 'সিঙ্ক হচ্ছে...',
    savedWillSyncMessage: 'স্থানীয়ভাবে সংরক্ষিত, অনলাইনে গেলে সিঙ্ক হবে',
    syncCompleteNoPending: 'সব কেস ইতিমধ্যেই সিঙ্ক করা হয়েছে',
    clinicianNotePrefix: 'চিকিৎসকের মন্তব্য:',
    clinicianDecisionConfirmed: 'চিকিৎসক নিশ্চিত করেছেন',
    clinicianDecisionOverridden: 'চিকিৎসক পরিবর্তন করেছেন',
    clinicianReviewHeading: 'চিকিৎসকের পর্যালোচনা',
    caseDetailTitle: 'কেসের বিস্তারিত',
    symptomsLabel: 'লক্ষণসমূহ',
    redFlagsLabel: 'বিপদচিহ্ন',
    closeLabel: 'বন্ধ করুন',
    voiceTapToSpeak: 'মুখে বলুন (বাংলা / English)',
    voiceListeningLabel: 'শুনছি... থামতে ট্যাপ করুন',
    voiceFallbackTitle: 'ভয়েস পাওয়া যায়নি — নিচের লক্ষণ ট্যাপ করুন',
    voiceFallbackSubtitle:
        'অফলাইন স্পিচ প্যাক না থাকলে আইকনগুলো থেকে সহজেই বেছে নিতে পারেন।',
    selectAtLeastOneSymptom: 'অন্তত একটি লক্ষণ নির্বাচন করুন',
    aiExplanationHeading:
        'সহজ ভাষায় এআই ব্যাখ্যা (WHO নির্দেশিকাভিত্তিক)',
    aiExplanationLoading: 'ডব্লিউএইচও নির্দেশিকা থেকে সহজ ব্যাখ্যা তৈরি হচ্ছে...',
    filterAll: 'সব',
    filterHospitalClinic: 'হাসপাতাল / ক্লিনিক',
    filterPharmacy: 'ফার্মেসি',
    minutesShort: 'মিনিট',
    settingsTitle: 'সেটিংস',
    settingsSubtitle: 'ভাষা, অফলাইন ডেটা এবং সিঙ্ক কনফিগারেশন',
    languageSectionTitle: 'অ্যাপের ভাষা',
    offlineDataSectionTitle: 'অফলাইন ডেটা অবস্থা',
    readyOfflineBadge: 'অফলাইনে প্রস্তুত',
    backendUrlSectionTitle: 'সার্ভার API ঠিকানা',
    backendUrlHint: 'LAN server URL',
    saveUrlButton: 'সংরক্ষণ করুন',
    urlSavedNotice: 'API ঠিকানা সংরক্ষণ করা হয়েছে',
    syncSectionTitle: 'সিঙ্ক অবস্থা',
    emergencyDialerLaunchedNotice: 'ডায়ালারে ৯৯৯ প্রস্তুত করা হয়েছে',
    voiceNoMatchNotice:
        'বলা কথা থেকে নির্দিষ্ট কার্ড পাওয়া যায়নি — নিচ থেকে একটি লক্ষণ বেছে নিন',
    liveGpsMapLabel: 'লাইভ জিপিএস অবস্থান • নিকটস্থ কেন্দ্র',
    timelineHeading: 'পরবর্তী পদক্ষেপের সময়সূচি',
    timelineDoNowLabel: 'এখনই করুন',
    timelineMonitorLabel: 'নজরে রাখুন',
    timelineEscalateLabel: 'কখন জরুরি সাহায্য নেবেন',
    emergencyDoNowText:
        'এখনই নিকটস্থ হাসপাতাল বা জরুরি বিভাগে যান, অথবা ৯৯৯-এ কল করুন।',
    emergencyMonitorText:
        'রোগীর শ্বাসপ্রশ্বাস, চেতনা এবং রক্তক্ষরণ বা তীব্রতা পরিবর্তনের দিকে খেয়াল রাখুন।',
    emergencyEscalateText:
        'শ্বাস নিতে কষ্ট হলে, অজ্ঞান হয়ে গেলে বা অবস্থা দ্রুত খারাপ হলে অ্যাম্বুলেন্স সহায়তা নিন।',
    clinicianDoNowText:
        'আজকের মধ্যেই নিকটস্থ কমিউনিটি ক্লিনিক বা উপজেলা স্বাস্থ্য কমপ্লেক্সে দেখান।',
    clinicianMonitorText:
        'পর্যাপ্ত পানি ও তরল পান নিশ্চিত করুন এবং জ্বর বা ব্যথা বাড়ছে কিনা খেয়াল রাখুন।',
    clinicianEscalateText:
        'শ্বাসকষ্ট, খিঁচুনি, অজ্ঞান হওয়া বা অতিরিক্ত রক্তক্ষরণ দেখা দিলে সাথে সাথে হাসপাতালে যান।',
    homeCareDoNowText:
        'বিশ্রাম নিন এবং পর্যাপ্ত নিরাপদ পানি ও তরল খাবার পান করুন।',
    homeCareMonitorText:
        'আগামী ২৪–৪৮ ঘণ্টা লক্ষণগুলো কমছে নাকি বাড়ছে তা পর্যবেক্ষণ করুন।',
    homeCareEscalateText:
        '৩ দিনের বেশি স্থায়ী হলে বা তীব্র শ্বাসকষ্ট, অজ্ঞান হওয়া বা খাবার খেতে না পারলে জরুরি সাহায্য নিন।',
    transparencyTitle: 'কেন এই ফলাফল এসেছে (নিরাপত্তা বিশ্লেষণ)',
    transparencySymptomsLabel: 'বিবেচিত লক্ষণ',
    transparencyDangerSignsLabel: 'বিপদচিহ্ন যাচাই',
    transparencyNoneReported: 'কোনোটিই পাওয়া যায়নি',
    transparencyRuleEngineLabel: 'সুরক্ষা নিয়ম ইঞ্জিন',
    transparencyRuleLocked: 'জরুরি নিয়ম লকড — AI এটি কমাতে পারবে না',
    transparencyRuleNoRedFlag: 'কোনো জরুরি লাল-সংকেত নিয়ম সক্রিয় হয়নি',
    transparencyEscalationLabel: 'অনিশ্চয়তা ও পর্যালোচনা',
    transparencyEscalatedYes: 'চিকিৎসকের পর্যালোচনার জন্য চিহ্নিত',
    transparencyEscalatedNo: 'সাধারণ প্রক্রিয়ায় সম্পন্ন',
    emergencyPharmacyWarning:
        'জরুরি অবস্থায় ফার্মেসি যথেষ্ট নয় — অনুগ্রহ করে হাসপাতাল বা স্বাস্থ্য কমপ্লেক্সে যান।',
    directionsTooltip: 'দিকনির্দেশনা',
    directionsUnavailableNotice: 'এই ডিভাইসে ম্যাপ অ্যাপ খোলা যায়নি',
    homeCareWarningWatchText:
        'তীব্র শ্বাসকষ্ট, খাওয়ায় অক্ষমতা বা অতিরিক্ত দুর্বলতা দেখা দিলে সাথে সাথে হাসপাতালে যান।',
    locationOffNotice: 'সঠিক দূরত্ব জানতে ফোনের লোকেশন (GPS) চালু করুন',
    openLocationSettingsLabel: 'সেটিংস খুলুন',
    locationPermissionDeniedNotice:
        'লোকেশন অনুমতি বন্ধ আছে — অ্যাপ সেটিংস থেকে অনুমতি দিন',
    locatingGpsLabel: 'জিপিএস অবস্থান খোঁজা হচ্ছে...',
  );

  /// English (en) translation map.
  static const AppStrings english = AppStrings._(
    appName: 'outpost',
    appTagline: 'Care, even without a signal',
    appOneLineTagline: 'How urgent is this, and what should I do next?',
    chooseLanguageTitle: 'Choose language',
    continueInBangla: 'Start in Bangla',
    continueInEnglish: 'Continue in English',
    securityNotice: 'Saved privately • Works offline',
    conceptDisclaimer: 'Clickable concept · not for medical use',
    offlineStatusBanner: 'Offline • Local safety rules active',
    navHome: 'Home',
    navHistory: 'History',
    navSettings: 'Settings',
    btnNext: 'Next',
    btnBack: 'Back',
    btnCallEmergency: 'Call emergency (999)',
    btnFindFacility: 'Find nearest clinic',
    startNewCheck: 'Start New Check',
    emergencyCallSheetTitle: 'National Emergency Service (999)',
    emergencyCallSheetNotice:
        'Prototype launches the phone dialer with 999 ready; it does not place an automatic call.',
    emergencyCallConfirm: 'Launch Dialer (999)',
    emergencyCallDismiss: 'Cancel',
    whoNeedsCareTitle: 'Who needs care?',
    whoNeedsCareSubtitle: 'Choose one to continue',
    forMyself: 'Myself',
    forChild: 'My child',
    forPregnant: 'Someone pregnant',
    privacyReassurance: 'Your health data stays on this device',
    privacySub: 'Private on this device. Sync when you choose.',
    symptomsTitle: 'Choose a symptom',
    symptomsSubtitle: 'Select primary symptoms to continue',
    symptomFever: 'Fever',
    symptomCoughBreathing: 'Cough / Breathing',
    symptomChestPain: 'Chest pain',
    symptomBleeding: 'Bleeding',
    symptomStomach: 'Stomach pain',
    symptomHeadache: 'Severe headache',
    symptomVomitingDiarrhea: 'Vomiting / Diarrhea',
    symptomPregnancy: 'Pregnancy concern',
    symptomInjury: 'Injury / trauma',
    symptomRash: 'Skin rash',
    symptomDizziness: 'Dizziness / faint',
    symptomOther: 'Other symptom',
    followUpTitle: 'Follow-up questions',
    followUpSubtitle: 'Step through 3 quick questions for a safe assessment',
    howLongHappening: 'How long has this been happening?',
    durationToday: 'Today',
    durationOneToTwo: '1–2 days',
    durationThreePlus: '3+ days',
    howSevereFeels: 'How severe does it feel?',
    severityMild: 'Mild',
    severityModerate: 'Moderate',
    severitySevere: 'Severe',
    areDangerSignsPresent: 'Are any danger signs present?',
    dangerSignsGuidance: 'If unsure, select "Yes, I am not sure"',
    dangerSignUnsureOption: 'Yes, I am not sure',
    dangerSignNoneOption: 'No, none of these',
    answerYes: 'Yes',
    answerNo: 'No',
    answerUnsure: 'Not sure',
    triageResultTitle: 'Triage Result',
    triageEmergency: 'Emergency',
    triageSeeClinicianToday: 'See a clinician today',
    triageHomeCare: 'Home care',
    nextStepHeading: 'Your next step',
    emergencyActionTitle: 'Go to a hospital now',
    emergencyActionSubtitle: 'Ask someone to go with you if possible.',
    clinicianTodayActionTitle: 'See a clinician today',
    clinicianTodayActionSubtitle: 'Rest. Ask someone to go with you.',
    homeCareActionTitle: 'Home care',
    homeCareActionSubtitle: 'Rest and drink fluids. Get help if worse.',
    reasonHeading: 'Clinical assessment rationale',
    guidelineSourceHeading: 'Guideline source citation',
    selfCareStepsHeading: 'Safe self-care & precautions',
    warningSignsWatchHeading: 'Warning signs to watch for',
    triageDisclaimer:
        'Vignette-tested prototype, not a medical diagnosis. In severe distress, seek emergency medical care immediately.',
    facilityTitle: 'Nearby facilities',
    facilitySubtitle: 'Offline cached facilities for this district',
    offlineMapPreview: 'Manda, Naogaon • Offline Map Preview',
    facilityDistance: 'Distance',
    facilityTypeHospital: 'Hospital / clinic',
    facilityTypeClinic: 'Community Clinic',
    facilityTypePharmacy: 'Pharmacy · not emergency care',
    statusOpenNow: 'Open now',
    statusClosed: 'Closed',
    callFacility: 'Call',
    offlineBadge: 'Offline • No signal needed',
    historyTitle: 'Case history',
    historySubtitle: 'Saved offline assessments and sync status',
    syncNowLabel: 'Sync Now',
    syncStatusPending: 'Pending',
    syncStatusSynced: 'Synced',
    syncStatusFailed: 'Failed',
    needsReviewBadge: 'Needs review',
    noCasesTitle: 'No saved assessments yet',
    noCasesSubtitle: 'Completed triage checks will appear here offline.',
    historyErrorMessage: 'Could not load case history. Please try again.',
    onlineStatusBanner: 'Online • Ready to sync',
    syncingLabel: 'Syncing...',
    savedWillSyncMessage: 'Saved locally, will sync',
    syncCompleteNoPending: 'All cases are already up to date',
    clinicianNotePrefix: 'Clinician note:',
    clinicianDecisionConfirmed: 'Confirmed by clinician',
    clinicianDecisionOverridden: 'Overridden by clinician',
    clinicianReviewHeading: 'Clinician Review',
    caseDetailTitle: 'Case Details',
    symptomsLabel: 'Symptoms',
    redFlagsLabel: 'Red flags',
    closeLabel: 'Close',
    voiceTapToSpeak: 'Speak symptoms (Bangla / English)',
    voiceListeningLabel: 'Listening... tap to stop',
    voiceFallbackTitle: 'Voice unavailable — tap a symptom instead',
    voiceFallbackSubtitle:
        'No offline speech pack detected. Tap any symptom card below.',
    selectAtLeastOneSymptom: 'Please select at least one symptom',
    aiExplanationHeading:
        'AI Plain-Language Explanation (Grounded in WHO)',
    aiExplanationLoading: 'Loading WHO-grounded plain-language summary...',
    filterAll: 'All',
    filterHospitalClinic: 'Hospital / Clinic',
    filterPharmacy: 'Pharmacy',
    minutesShort: 'min',
    settingsTitle: 'Settings',
    settingsSubtitle: 'Language, offline data, and sync configuration',
    languageSectionTitle: 'App Language',
    offlineDataSectionTitle: 'Offline Data Status',
    readyOfflineBadge: 'Ready offline',
    backendUrlSectionTitle: 'Backend API URL',
    backendUrlHint: 'LAN server URL',
    saveUrlButton: 'Save URL',
    urlSavedNotice: 'Backend API URL updated',
    syncSectionTitle: 'Sync Status',
    emergencyDialerLaunchedNotice: 'Dialer opened with 999 ready',
    voiceNoMatchNotice:
        'Could not match a specific card — please tap a symptom below',
    liveGpsMapLabel: 'Live GPS location • Nearest clinics',
    timelineHeading: 'Smart triage timeline',
    timelineDoNowLabel: 'Do right now',
    timelineMonitorLabel: 'Monitor closely',
    timelineEscalateLabel: 'Escalate immediately if',
    emergencyDoNowText:
        'Go to the nearest hospital or emergency department immediately, or call 999.',
    emergencyMonitorText:
        'Watch breathing, responsiveness, and any worsening bleeding or chest distress while in transit.',
    emergencyEscalateText:
        'If breathing stops, consciousness drops, or symptoms worsen rapidly, call 999 for emergency transport.',
    clinicianDoNowText:
        'Visit a community clinic, health complex, or qualified clinician today.',
    clinicianMonitorText:
        'Rest, stay hydrated with safe fluids, and track whether fever, pain, or weakness worsens.',
    clinicianEscalateText:
        'Seek emergency hospital care immediately if breathing trouble, confusion, convulsions, or heavy bleeding starts.',
    homeCareDoNowText:
        'Rest at home and drink plenty of safe water or oral fluids.',
    homeCareMonitorText:
        'Check every few hours over the next 24–48 hours to ensure symptoms are improving.',
    homeCareEscalateText:
        'Seek care today if symptoms last 3+ days, or go to emergency care if severe breathing trouble or inability to drink appears.',
    transparencyTitle: 'Why this result (Safety audit)',
    transparencySymptomsLabel: 'Symptoms considered',
    transparencyDangerSignsLabel: 'Danger signs checked',
    transparencyNoneReported: 'None reported',
    transparencyRuleEngineLabel: 'Rule engine status',
    transparencyRuleLocked: 'Emergency rule locked — AI cannot downgrade',
    transparencyRuleNoRedFlag: 'No emergency red-flag rule triggered',
    transparencyEscalationLabel: 'Escalation & review',
    transparencyEscalatedYes: 'Flagged for clinician review',
    transparencyEscalatedNo: 'Standard deterministic evaluation',
    emergencyPharmacyWarning:
        'A pharmacy is not equipped for an emergency — please go to a hospital or clinic.',
    directionsTooltip: 'Directions',
    directionsUnavailableNotice: 'Could not open maps app on this device',
    homeCareWarningWatchText:
        'If breathing difficulty, inability to drink, or severe weakness develops, seek emergency care immediately.',
    locationOffNotice: 'Turn on Location (GPS) for accurate distances',
    openLocationSettingsLabel: 'Open settings',
    locationPermissionDeniedNotice:
        'Location permission is disabled — enable it in App Settings',
    locatingGpsLabel: 'Finding GPS location...',
  );

  /// Resolves the string translations for the specified [AppLanguage].
  static AppStrings of(AppLanguage language) {
    return switch (language) {
      AppLanguage.bn => bangla,
      AppLanguage.en => english,
    };
  }
}
