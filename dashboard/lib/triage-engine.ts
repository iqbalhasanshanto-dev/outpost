/**
 * Client-side deterministic WHO clinical triage engine, voice mapper, and
 * offline/live facility routing for the Outpost Live Web App.
 *
 * Mirrors the Flutter Android app's 9-rule RedFlagEngine, uncertainty
 * escalation, and Haversine facility routing so judges can test Outpost
 * 100% client-side (even in simulated Offline / Airplane Mode).
 */

import type { ForWhom, TriageLevel } from "./api";

export type AppLanguage = "bn" | "en";
export type SymptomDuration = "today" | "oneToTwoDays" | "threePlusDays";
export type SymptomSeverity = "mild" | "moderate" | "severe";
export type FacilityType = "hospital" | "clinic" | "pharmacy";

export interface RedFlagRule {
  id: string;
  titleBn: string;
  titleEn: string;
  guidelineSource: string;
  sectionCitation: string;
  applicableForWhom?: ForWhom;
  showInChecklist?: boolean;
}

export interface WebTriageResult {
  level: TriageLevel;
  reasonBn: string;
  reasonEn: string;
  guidelineSource: string;
  sectionCitation: string;
  ruleLocked: boolean;
  needsClinicianReview: boolean;
  triggeredRedFlags: string[];
}

export interface FacilityRecord {
  id: string;
  nameBn: string;
  nameEn: string;
  type: FacilityType;
  lat: number;
  lon: number;
  phone: string;
  address: string;
}

export interface NearbyFacility extends FacilityRecord {
  distanceKm: number;
  travelTimeMin: number;
}

export const DEFAULT_CENTER = {
  lat: 24.7697,
  lon: 88.6852,
  labelBn: "মান্দা, নওগাঁ • অফলাইন ম্যাপ প্রাকদর্শন",
  labelEn: "Manda, Naogaon • Offline Map Preview",
} as const;

/** Canonical WHO-aligned deterministic danger-sign rules matching Flutter RedFlagEngine. */
export const RED_FLAG_RULES: readonly RedFlagRule[] = [
  {
    id: "chest_pain_or_pressure",
    titleBn: "বুকে তীব্র ব্যথা বা প্রচণ্ড চাপ অনুভব করা (হৃদরোগের জরুরি লক্ষণ)",
    titleEn: "Severe chest pain, tightness, or pressure radiating to arm or jaw",
    guidelineSource: "WHO Package of Essential NCD Interventions (PEN)",
    sectionCitation: "Protocol 1: Acute Coronary Syndrome and Chest Pain",
  },
  {
    id: "severe_difficulty_breathing",
    titleBn: "তীব্র শ্বাসকষ্ট, দ্রুত শ্বাস নেওয়া বা বুক অস্বাভাবিক দেবে যাওয়া",
    titleEn: "Severe difficulty breathing, rapid breathing, or chest indrawing",
    guidelineSource: "WHO Emergency Triage Assessment and Treatment (ETAT)",
    sectionCitation: "Section 1: Airway and Breathing Emergencies",
  },
  {
    id: "uncontrolled_bleeding",
    titleBn: "অনিয়ন্ত্রিত বা অতিরিক্ত রক্তক্ষরণ যা চেপে ধরেও থামছে না",
    titleEn: "Uncontrolled active bleeding not stopping with direct pressure",
    guidelineSource: "WHO Emergency Triage Assessment and Treatment (ETAT)",
    sectionCitation: "Section 2: Circulation and Shock Management",
  },
  {
    id: "convulsions_or_unconscious",
    titleBn: "খিঁচুনি হওয়া, খিঁচুনির ইতিহাস বা অজ্ঞান/অচেতন হয়ে যাওয়া",
    titleEn:
      "Active convulsions, seizure history during illness, or loss of consciousness",
    guidelineSource: "WHO IMCI Chart Booklet / ETAT Guidelines",
    sectionCitation: "General Danger Signs: Convulsions & Lethargy",
  },
  {
    id: "unable_to_drink_or_breastfeed",
    titleBn: "শিশু কোনো তরল, পানি বা বুকের দুধ পান করতে পারছে না",
    titleEn: "Child is completely unable to drink or breastfeed",
    guidelineSource: "WHO Integrated Management of Childhood Illness (IMCI)",
    sectionCitation: "Step 1: Assess General Danger Signs in Children (2m–5y)",
    applicableForWhom: "child",
  },
  {
    id: "vomiting_everything",
    titleBn: "শিশু যা খাচ্ছে তা-ই সঙ্গে সঙ্গে বমি করে ফেলে দিচ্ছে",
    titleEn: "Child vomits everything consumed immediately",
    guidelineSource: "WHO Integrated Management of Childhood Illness (IMCI)",
    sectionCitation: "Step 1: Assess General Danger Signs in Children (2m–5y)",
    applicableForWhom: "child",
  },
  {
    id: "pregnancy_severe_abdominal_pain_or_bleeding",
    titleBn: "গর্ভাবস্থায় পেটে তীব্র অসহ্য যন্ত্রণা অথবা যোনিপথে রক্তপাত",
    titleEn: "Severe abdominal pain or vaginal bleeding during pregnancy",
    guidelineSource:
      "WHO Managing Complications in Pregnancy and Childbirth (MCPC)",
    sectionCitation: "Section S-1: Emergency Obstetric Triage and Haemorrhage",
    applicableForWhom: "pregnant",
  },
  {
    id: "pregnancy_headache_blurred_vision",
    titleBn:
      "গর্ভাবস্থায় তীব্র মাথা ব্যথার সাথে চোখে ঝাপসা দেখা (এক্লাম্পশিয়ার লক্ষণ)",
    titleEn:
      "Severe headache with blurred vision during pregnancy (Pre-eclampsia)",
    guidelineSource:
      "WHO Managing Complications in Pregnancy and Childbirth (MCPC)",
    sectionCitation:
      "Section S-5: Elevated Blood Pressure and Severe Pre-eclampsia",
    applicableForWhom: "pregnant",
  },
  {
    id: "fever_with_stiff_neck_or_confusion",
    titleBn: "তীব্র জ্বরের সাথে ঘাড় শক্ত হয়ে যাওয়া বা অসংলগ্ন প্রলাপ ও বিভ্রান্তি",
    titleEn:
      "High fever accompanied by stiff neck, acute confusion, or altered mental state",
    guidelineSource: "WHO Primary Care Pocket Book of Severe Infections",
    sectionCitation: "Chapter 4: Acute Bacterial Meningitis & Encephalitis",
  },
  {
    id: "young_infant_danger",
    titleBn:
      "নবজাতক বা ২ মাসের কম বয়সী শিশুর জ্বর, শ্বাসকষ্ট, দুর্বলতা বা খাওয়ায় অনীহা",
    titleEn:
      "Young infant (< 2 months) with fever, breathing trouble, poor feeding, lethargy, or convulsions",
    guidelineSource: "WHO Integrated Management of Childhood Illness (IMCI)",
    sectionCitation:
      "Young Infant Protocol (0–2 Months): Possible Serious Bacterial Infection",
    applicableForWhom: "child",
    showInChecklist: false,
  },
  {
    id: "anaphylaxis_allergic_emergency",
    titleBn:
      "মুখ, ঠোঁট বা জিহ্বা ফুলে যাওয়া অথবা ফুসকুড়ির সাথে শ্বাসকষ্ট (তীব্র অ্যালার্জি)",
    titleEn:
      "Facial, lip, or tongue swelling, or skin rash with breathing difficulty (possible anaphylaxis)",
    guidelineSource: "WHO Primary Care Clinical Guidelines",
    sectionCitation: "Chapter 9: Severe Allergic Reactions & Anaphylaxis",
  },
  {
    id: "stroke_fast_signs",
    titleBn:
      "হঠাৎ মুখ বেঁকে যাওয়া, এক হাত-পা অবশ হওয়া বা কথা জড়িয়ে যাওয়া (স্ট্রোকের লক্ষণ)",
    titleEn:
      "Sudden face drooping, arm weakness, or slurred speech (FAST stroke signs)",
    guidelineSource: "WHO Package of Essential NCD Interventions (PEN)",
    sectionCitation: "Protocol 2: Acute Stroke Recognition & Immediate Referral",
  },
  {
    id: "acute_poisoning_or_envenomation",
    titleBn: "সাপে কাটা, বিষক্রিয়া, কুকুর/প্রাণীর কামড় বা গুরুতর পুড়ে যাওয়া",
    titleEn:
      "Snakebite, acute poisoning, suspected rabies animal bite, or major burn",
    guidelineSource: "WHO Emergency Triage Assessment and Treatment (ETAT)",
    sectionCitation: "Section 6: Poisoning, Envenomation & Major Trauma",
  },
  {
    id: "dengue_hemorrhagic_warning",
    titleBn: "জ্বরের সাথে যেকোনো ধরনের রক্তক্ষরণ (গুরুতর ডেঙ্গুর সতর্কতা সংকেত)",
    titleEn: "Fever accompanied by any bleeding (severe dengue warning sign)",
    guidelineSource:
      "WHO Dengue Guidelines for Diagnosis, Treatment, Prevention and Control",
    sectionCitation:
      "Chapter 2: Warning Signs & Severe Dengue Emergency Referral",
    showInChecklist: false,
  },
];

export const SYMPTOM_OPTIONS = [
  { id: "fever", labelBn: "জ্বর", labelEn: "Fever" },
  {
    id: "breathing",
    labelBn: "কাশি বা শ্বাসকষ্ট",
    labelEn: "Cough / Breathing",
  },
  { id: "chest_pain", labelBn: "বুকে তীব্র ব্যথা", labelEn: "Chest pain" },
  { id: "bleeding", labelBn: "রক্তক্ষরণ", labelEn: "Bleeding" },
  { id: "stomach", labelBn: "পেটে তীব্র ব্যথা", labelEn: "Stomach pain" },
  {
    id: "headache",
    labelBn: "তীব্র মাথা ব্যথা",
    labelEn: "Severe headache",
  },
  {
    id: "diarrhea",
    labelBn: "বমি বা পাতলা পায়খানা",
    labelEn: "Vomiting / Diarrhea",
  },
  {
    id: "pregnancy",
    labelBn: "গর্ভকালীন সমস্যা",
    labelEn: "Pregnancy concern",
  },
  { id: "injury", labelBn: "আঘাত", labelEn: "Injury / trauma" },
  {
    id: "dizziness",
    labelBn: "মাথা ঘোরা বা অজ্ঞান",
    labelEn: "Dizziness / faint",
  },
  { id: "rash", labelBn: "ত্বকে ফুসকুড়ি", labelEn: "Skin rash" },
  { id: "other", labelBn: "অন্যান্য লক্ষণ", labelEn: "Other symptom" },
] as const;

export function getApplicableRedFlags(
  forWhom: ForWhom,
  symptoms: string[]
): RedFlagRule[] {
  const isPregnantContext =
    forWhom === "pregnant" || symptoms.includes("pregnancy");
  return RED_FLAG_RULES.filter((rule) => {
    if (rule.showInChecklist === false) return false;
    if (!rule.applicableForWhom) return true;
    if (rule.applicableForWhom === forWhom) return true;
    if (isPregnantContext && rule.applicableForWhom === "pregnant") return true;
    return false;
  });
}

const YOUNG_INFANT_DANGER_SYMPTOMS = new Set([
  "fever",
  "breathing",
  "diarrhea",
  "bleeding",
  "stomach",
]);

/** Canonical 4-layer deterministic triage evaluation matching Flutter and Python eval. */
export function evaluateWebTriage(input: {
  forWhom: ForWhom;
  symptoms: string[];
  duration: SymptomDuration;
  severity: SymptomSeverity;
  dangerSigns: string[];
  unsureDangerSigns: boolean;
  isYoungInfant?: boolean;
}): WebTriageResult {
  const {
    forWhom,
    symptoms,
    duration,
    severity,
    dangerSigns,
    unsureDangerSigns,
    isYoungInfant = false,
  } = input;

  const allFlags = new Set<string>([...symptoms, ...dangerSigns]);
  const isPregnantContext =
    forWhom === "pregnant" || symptoms.includes("pregnancy");

  if (dangerSigns.includes("facial_swelling_or_severe_allergy")) {
    allFlags.add("anaphylaxis_allergic_emergency");
  }
  if (dangerSigns.includes("sudden_face_arm_speech_weakness")) {
    allFlags.add("stroke_fast_signs");
  }
  if (dangerSigns.includes("poisoning_snakebite_or_severe_burn")) {
    allFlags.add("acute_poisoning_or_envenomation");
  }

  if (symptoms.includes("chest_pain")) allFlags.add("chest_pain_or_pressure");
  if (symptoms.includes("breathing") && severity === "severe") {
    allFlags.add("severe_difficulty_breathing");
  }
  if (symptoms.includes("bleeding") && severity === "severe") {
    allFlags.add("uncontrolled_bleeding");
  }
  if (symptoms.includes("rash") && symptoms.includes("breathing")) {
    allFlags.add("anaphylaxis_allergic_emergency");
  }
  if (symptoms.includes("fever") && symptoms.includes("bleeding")) {
    allFlags.add("dengue_hemorrhagic_warning");
  }
  if (isPregnantContext) {
    if (
      symptoms.includes("bleeding") ||
      (symptoms.includes("stomach") && severity === "severe")
    ) {
      allFlags.add("pregnancy_severe_abdominal_pain_or_bleeding");
    }
    if (symptoms.includes("headache") && severity === "severe") {
      allFlags.add("pregnancy_headache_blurred_vision");
    }
  }

  if (forWhom === "child" && isYoungInfant) {
    const hasExplicitDangerSign = dangerSigns.some(
      (flag) => flag !== "unsure_danger_signs"
    );
    const hasYoungInfantSymptom = symptoms.some((s) =>
      YOUNG_INFANT_DANGER_SYMPTOMS.has(s)
    );
    if (hasYoungInfantSymptom || hasExplicitDangerSign) {
      allFlags.add("young_infant_danger");
    }
  }

  // Layer 1: Deterministic WHO RedFlagEngine (locked — cannot be downgraded)
  for (const rule of RED_FLAG_RULES) {
    if (
      rule.applicableForWhom &&
      rule.applicableForWhom !== forWhom &&
      !(isPregnantContext && rule.applicableForWhom === "pregnant")
    ) {
      continue;
    }
    if (allFlags.has(rule.id)) {
      return {
        level: "emergency",
        reasonBn: `রেড-ফ্ল্যাগ বিপদচিহ্ন পাওয়া গেছে: ${rule.titleBn}। অবিলম্বে জরুরি স্বাস্থ্যসেবা নিশ্চিত করুন।`,
        reasonEn: `Critical danger sign identified: ${rule.titleEn}. Seek emergency medical care immediately.`,
        guidelineSource: rule.guidelineSource,
        sectionCitation: rule.sectionCitation,
        ruleLocked: true,
        needsClinicianReview: true,
        triggeredRedFlags: Array.from(new Set([...dangerSigns, rule.id])),
      };
    }
  }

  // Layer 2: Empty symptom fail-safe -> seeClinicianToday
  if (symptoms.length === 0) {
    return {
      level: "seeClinicianToday",
      reasonBn:
        "লক্ষণ সংক্রান্ত পর্যাপ্ত তথ্য না থাকায় সুরক্ষার স্বার্থে আজই একজন স্বাস্থ্যকর্মীর পরামর্শ নেওয়ার নির্দেশ দেওয়া হচ্ছে।",
      reasonEn:
        "Incomplete symptom intake reported. As a clinical safety precaution, a same-day medical assessment is advised.",
      guidelineSource: "WHO Primary Care Clinical Safety Guidelines",
      sectionCitation:
        "Section 1.4: Protocol for Incomplete History and Risk Mitigation",
      ruleLocked: false,
      needsClinicianReview: true,
      triggeredRedFlags: [],
    };
  }

  // Layer 3: Base Urgency Level (identical across Dart, TS, and Python)
  const isChildYoungInfant = forWhom === "child" && isYoungInfant;
  const baseIsClinicianToday =
    severity === "severe" ||
    severity === "moderate" ||
    duration === "threePlusDays" ||
    isChildYoungInfant;

  const baseLevel: TriageLevel = baseIsClinicianToday
    ? "seeClinicianToday"
    : "homeCare";

  // Layer 4: Uncertainty Escalation
  const isUncertain =
    unsureDangerSigns ||
    dangerSigns.includes("unsure_danger_signs") ||
    (symptoms.length === 1 && symptoms.includes("other"));

  if (isUncertain) {
    const escalatedLevel: TriageLevel =
      baseLevel === "seeClinicianToday" ? "emergency" : "seeClinicianToday";
    return {
      level: escalatedLevel,
      reasonBn:
        escalatedLevel === "emergency"
          ? "লক্ষণ বা বিপদচিহ্ন সম্পর্কে অনিশ্চয়তা থাকায় সর্বোচ্চ সতর্কতা হিসেবে অবিলম্বে জরুরি স্বাস্থ্যকেন্দ্রে যাওয়ার পরামর্শ দেওয়া হচ্ছে।"
          : "বিপদচিহ্ন সম্পর্কে নিশ্চিত না হওয়ায় নিরাপত্তার জন্য আজই একজন চিকিৎসক দেখানোর পরামর্শ দেওয়া হচ্ছে এবং কেসটি পর্যালোচনার জন্য চিহ্নিত করা হয়েছে।",
      reasonEn:
        escalatedLevel === "emergency"
          ? "Because danger signs are uncertain on top of moderate/severe or prolonged symptoms, urgency is escalated to emergency care."
          : "Input is unclear or marked unsure; urgency is escalated one level up for clinician review today.",
      guidelineSource: "WHO Primary Care Clinical Guidelines",
      sectionCitation: "Section 1.4: Uncertainty and Safe Escalation",
      ruleLocked: escalatedLevel === "emergency",
      needsClinicianReview: true,
      triggeredRedFlags: unsureDangerSigns ? ["unsure_danger_signs"] : [],
    };
  }

  if (baseLevel === "seeClinicianToday") {
    return {
      level: "seeClinicianToday",
      reasonBn: isChildYoungInfant
        ? "২ মাসের কম বয়সী শিশুর যেকোনো লক্ষণের জন্য আজই চিকিৎসকের সরাসরি পরীক্ষা আবশ্যক।"
        : "লক্ষণের তীব্রতা বা স্থায়িত্বকাল বিবেচনায় আজকের মধ্যেই নিকটস্থ ক্লিনিক বা চিকিৎসকের কাছে সরাসরি মূল্যায়ন করা প্রয়োজন।",
      reasonEn: isChildYoungInfant
        ? "Young infants under 2 months require same-day clinical evaluation even for minor symptoms."
        : "Moderate, severe, or persistent symptoms (3+ days) require same-day clinical assessment.",
      guidelineSource:
        forWhom === "child"
          ? "WHO Integrated Management of Childhood Illness (IMCI)"
          : isPregnantContext
            ? "WHO Managing Complications in Pregnancy and Childbirth (MCPC)"
            : "WHO Primary Care Clinical Guidelines",
      sectionCitation: isChildYoungInfant
        ? "Young Infant Protocol (0–2 Months): Same-Day Clinical Assessment"
        : forWhom === "child"
          ? "Step 2: Same-Day Pediatric Clinical Assessment"
          : isPregnantContext
            ? "Section S-2: Antenatal Clinical Review"
            : "Section 2.1: Persistent or Moderate Symptom Evaluation",
      ruleLocked: false,
      needsClinicianReview: true,
      triggeredRedFlags: [],
    };
  }

  return {
    level: "homeCare",
    reasonBn:
      "কোনো জরুরি বিপদচিহ্ন পাওয়া যায়নি এবং লক্ষণগুলো মৃদু পর্যায়ে রয়েছে। বাড়িতে বিশ্রাম নিন, পর্যাপ্ত নিরাপদ পানি ও তরল পান করুন এবং অবস্থার ওপর নজর রাখুন।",
    reasonEn:
      "No emergency danger signs were identified and symptoms are currently mild. Rest at home, drink plenty of safe fluids, and monitor closely for any worsening.",
    guidelineSource: "WHO Primary Care Clinical Guidelines",
    sectionCitation: "Section 3.1: Supportive Home Care & Watchful Waiting",
    ruleLocked: false,
    needsClinicianReview: false,
    triggeredRedFlags: [],
  };
}

const VOICE_KEYWORDS: Record<string, string[]> = {
  fever: ["জ্বর", "গা গরম", "তাপমাত্রা", "fever", "temperature", "chills"],
  breathing: [
    "কাশি",
    "শ্বাসকষ্ট",
    "শ্বাস নিতে কষ্ট",
    "দম বন্ধ",
    "গলা ব্যথা",
    "গলাব্যথা",
    "সর্দি",
    "ঠান্ডা",
    "cough",
    "coughing",
    "breathing",
    "shortness of breath",
    "dyspnea",
    "sore throat",
    "throat",
    "common cold",
    "cold and cough",
    "catching a cold",
  ],
  chest_pain: [
    "বুকে ব্যথা",
    "বুকে চাপ",
    "বুক ব্যথা",
    "chest pain",
    "chest tightness",
    "chest pressure",
  ],
  bleeding: [
    "রক্তক্ষরণ",
    "রক্তপাত",
    "রক্ত পড়",
    "রক্ত পড়",
    "রক্ত বের",
    "রক্ত বমি",
    "bleeding",
    "blood",
    "hemorrhage",
  ],
  stomach: [
    "পেটে ব্যথা",
    "পেট ব্যথা",
    "পেট খারাপ",
    "পেটে যন্ত্রণা",
    "stomach",
    "abdominal pain",
    "belly pain",
  ],
  headache: ["মাথা ব্যথা", "মাথাব্যথা", "headache", "migraine"],
  diarrhea: [
    "বমি",
    "পাতলা পায়খানা",
    "পাতলা পায়খানা",
    "ডায়রিয়া",
    "ডায়রিয়া",
    "vomit",
    "vomiting",
    "diarrhea",
    "diarrhoea",
  ],
  pregnancy: ["গর্ভ", "গর্ভবতী", "গর্ভকালীন", "pregnant", "pregnancy"],
  injury: [
    "আঘাত",
    "ইনজুরি",
    "কেটে গেছে",
    "হাত কেটে",
    "পা কেটে",
    "কাটা",
    "চোট",
    "পড়ে গেছে",
    "পড়ে গেছে",
    "injury",
    "injured",
    "wound",
    "trauma",
    "cut",
  ],
  dizziness: [
    "মাথা ঘোরা",
    "মাথা ঘুরছে",
    "মাথা ঘুরতেছে",
    "মাথা চক্কর",
    "অজ্ঞান",
    "dizzy",
    "dizziness",
    "faint",
    "fainting",
  ],
  rash: ["ফুসকুড়ি", "ফুসকুড়ি", "চুলকানি", "র‍্যাশ", "র্যাশ", "rash", "skin rash", "itching", "hives"],
};

const CLAUSE_SPLIT_RE = /[.,;!?।]+|\s+(?:but|এবং|কিন্তু|তবে)\s+/i;
const ASCII_WORD_RE = /^[a-z0-9\s\-]+$/;
const EN_NEGATION_BEFORE_RE =
  /\b(no|not|without|never|denies|none|don't have|doesn't have)\b/i;
const BN_NEGATION_AFTER_RE = /(নেই|নাই|না|হয়নি|হয়নি|নয়|নয়)/;

function escapeRegex(value: string): string {
  return value.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

function matchesClause(clause: string, keyword: string): boolean {
  if (ASCII_WORD_RE.test(keyword)) {
    const pattern = new RegExp(`\\b${escapeRegex(keyword)}\\b`, "gi");
    let match: RegExpExecArray | null;
    while ((match = pattern.exec(clause)) !== null) {
      const before = clause.slice(0, match.index);
      const after = clause.slice(match.index + match[0].length);
      if (EN_NEGATION_BEFORE_RE.test(before)) continue;
      if (BN_NEGATION_AFTER_RE.test(after)) continue;
      return true;
    }
    return false;
  }

  let startIndex = 0;
  while (true) {
    const idx = clause.indexOf(keyword, startIndex);
    if (idx === -1) return false;
    const before = clause.slice(0, idx);
    const after = clause.slice(idx + keyword.length);
    if (!EN_NEGATION_BEFORE_RE.test(before) && !BN_NEGATION_AFTER_RE.test(after)) {
      return true;
    }
    startIndex = idx + keyword.length;
  }
}

export function extractSymptomsFromVoice(transcript: string): string[] {
  const normalized = transcript.trim().toLowerCase();
  if (!normalized) return [];
  const clauses = normalized
    .split(CLAUSE_SPLIT_RE)
    .map((c) => c.trim())
    .filter(Boolean);
  const matched: string[] = [];
  for (const clause of clauses) {
    for (const [id, terms] of Object.entries(VOICE_KEYWORDS)) {
      if (matched.includes(id)) continue;
      if (terms.some((term) => matchesClause(clause, term))) {
        matched.push(id);
      }
    }
  }
  return matched;
}

export function haversineKm(
  lat1: number,
  lon1: number,
  lat2: number,
  lon2: number
): number {
  const R = 6371;
  const toRad = (deg: number) => (deg * Math.PI) / 180;
  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLon / 2) ** 2;
  return R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

export function sortFacilitiesNearby(
  facilities: FacilityRecord[],
  originLat: number,
  originLon: number,
  maxDistanceKm = 50
): NearbyFacility[] {
  const mapped: NearbyFacility[] = facilities.map((f) => {
    const distanceKm = haversineKm(originLat, originLon, f.lat, f.lon);
    const travelTimeMin = Math.max(2, Math.round((distanceKm / 12) * 60));
    return { ...f, distanceKm, travelTimeMin };
  });
  mapped.sort((a, b) => a.distanceKm - b.distanceKm);
  const within = mapped.filter((f) => f.distanceKm <= maxDistanceKm);
  return within.length > 0 ? within : mapped.slice(0, 8);
}

/** Bundled offline baseline facilities across Bangladesh (mirrored from app/assets/clinics/demo_clinics.json). */
export const BUNDLED_FACILITIES: readonly FacilityRecord[] = [
  {
    id: "manda_uhc",
    nameBn: "মান্দা উপজেলা স্বাস্থ্য কমপ্লেক্স",
    nameEn: "Manda Upazila Health Complex",
    type: "hospital",
    lat: 24.7738,
    lon: 88.6857,
    phone: "01730324501",
    address: "Prasadpur, Manda, Naogaon",
  },
  {
    id: "kalikapur_cc",
    nameBn: "কালিকাপুর কমিউনিটি ক্লিনিক",
    nameEn: "Kalikapur Community Clinic",
    type: "clinic",
    lat: 24.7615,
    lon: 88.6782,
    phone: "",
    address: "Kalikapur, Manda, Naogaon",
  },
  {
    id: "kusumba_usc",
    nameBn: "কুসুম্বা ইউনিয়ন স্বাস্থ্য ও পরিবার কল্যাণ কেন্দ্র",
    nameEn: "Kusumba Union Health & Family Welfare Center",
    type: "clinic",
    lat: 24.7492,
    lon: 88.6974,
    phone: "",
    address: "Kusumba, Manda, Naogaon",
  },
  {
    id: "jonoseba_pharmacy",
    nameBn: "জনসেবা ফার্মেসি",
    nameEn: "Jonoseba Pharmacy",
    type: "pharmacy",
    lat: 24.7712,
    lon: 88.6841,
    phone: "",
    address: "Manda Bazar, Naogaon",
  },
  {
    id: "naogaon_sadar_hospital",
    nameBn: "নওগাঁ ২৫০ শয্যা জেলা সদর হাসপাতাল",
    nameEn: "Naogaon 250-Bed District Sadar Hospital",
    type: "hospital",
    lat: 24.8056,
    lon: 88.9433,
    phone: "074162412",
    address: "Hospital Road, Naogaon",
  },
  {
    id: "rmch_rajshahi",
    nameBn: "রাজশাহী মেডিকেল কলেজ হাসপাতাল",
    nameEn: "Rajshahi Medical College Hospital",
    type: "hospital",
    lat: 24.3716,
    lon: 88.5877,
    phone: "0721772150",
    address: "Laxmipur, Rajshahi",
  },
  {
    id: "islami_bank_mch_rajshahi",
    nameBn: "ইসলামী ব্যাংক মেডিকেল কলেজ হাসপাতাল",
    nameEn: "Islami Bank Medical College Hospital",
    type: "hospital",
    lat: 24.4079,
    lon: 88.6061,
    phone: "0721761501",
    address: "Nowdapara, Airport Road, Rajshahi",
  },
  {
    id: "lazz_pharma_rajshahi",
    nameBn: "লাজ ফার্মা রাজশাহী",
    nameEn: "Lazz Pharma Rajshahi",
    type: "pharmacy",
    lat: 24.3741,
    lon: 88.5928,
    phone: "",
    address: "Laxmipur / Bhadra, Rajshahi",
  },
  {
    id: "chapainawabganj_sadar_hospital",
    nameBn: "২৫০ শয্যা বিশিষ্ট জেলা হাসপাতাল, চাঁপাইনবাবগঞ্জ",
    nameEn: "250-Bed District Hospital, Chapainawabganj",
    type: "hospital",
    lat: 24.5965,
    lon: 88.2775,
    phone: "078152301",
    address: "Hospital Road, Chapainawabganj",
  },
  {
    id: "chapainawabganj_mch_clinic",
    nameBn: "মা ও শিশু কল্যাণ কেন্দ্র, চাঁপাইনবাবগঞ্জ",
    nameEn: "Mother & Child Welfare Center, Chapainawabganj",
    type: "clinic",
    lat: 24.5952,
    lon: 88.2748,
    phone: "078152411",
    address: "Sadar, Chapainawabganj",
  },
  {
    id: "shibganj_uhc_chapai",
    nameBn: "শিবগঞ্জ উপজেলা স্বাস্থ্য কমপ্লেক্স",
    nameEn: "Shibganj Upazila Health Complex",
    type: "hospital",
    lat: 24.6836,
    lon: 88.1618,
    phone: "01730324514",
    address: "Shibganj, Chapainawabganj",
  },
  {
    id: "dmch_dhaka",
    nameBn: "ঢাকা মেডিকেল কলেজ হাসপাতাল",
    nameEn: "Dhaka Medical College Hospital",
    type: "hospital",
    lat: 23.7258,
    lon: 90.3976,
    phone: "0255165088",
    address: "Secretariat Road, Dhaka",
  },
  {
    id: "shishu_dhaka",
    nameBn: "বাংলাদেশ শিশু হাসপাতাল ও ইনস্টিটিউট",
    nameEn: "Bangladesh Shishu Hospital & Institute",
    type: "hospital",
    lat: 23.7731,
    lon: 90.3679,
    phone: "0248110117",
    address: "Sher-e-Bangla Nagar, Dhaka",
  },
  {
    id: "lazz_pharma_dhaka",
    nameBn: "লাজ ফার্মা কলাবাগান",
    nameEn: "Lazz Pharma Kalabagan",
    type: "pharmacy",
    lat: 23.7484,
    lon: 90.3821,
    phone: "",
    address: "Kalabagan, Dhaka",
  },
  {
    id: "chattogram_mch",
    nameBn: "চট্টগ্রাম মেডিকেল কলেজ হাসপাতাল",
    nameEn: "Chattogram Medical College Hospital",
    type: "hospital",
    lat: 22.3591,
    lon: 91.8307,
    phone: "031619400",
    address: "Panchlaish, Chattogram",
  },
  {
    id: "sylhet_osmani_mch",
    nameBn: "সিলেট এম. এ. জি. ওসমানী মেডিকেল কলেজ হাসপাতাল",
    nameEn: "Sylhet M.A.G. Osmani Medical College Hospital",
    type: "hospital",
    lat: 24.9012,
    lon: 91.8535,
    phone: "0821713667",
    address: "Medical Road, Sylhet",
  },
  {
    id: "khulna_mch",
    nameBn: "খুলনা মেডিকেল কলেজ হাসপাতাল",
    nameEn: "Khulna Medical College Hospital",
    type: "hospital",
    lat: 22.8286,
    lon: 89.5382,
    phone: "041760350",
    address: "Boyra, Khulna",
  },
  {
    id: "barishal_sb_mch",
    nameBn: "শের-ই-বাংলা মেডিকেল কলেজ হাসপাতাল",
    nameEn: "Sher-e-Bangla Medical College Hospital",
    type: "hospital",
    lat: 22.6865,
    lon: 90.3612,
    phone: "04312173547",
    address: "Band Road, Barishal",
  },
  {
    id: "rangpur_mch",
    nameBn: "রংপুর মেডিকেল কলেজ হাসপাতাল",
    nameEn: "Rangpur Medical College Hospital",
    type: "hospital",
    lat: 25.7662,
    lon: 89.2335,
    phone: "052162100",
    address: "Medical Purbo Gate, Rangpur",
  },
  {
    id: "mymensingh_mch",
    nameBn: "ময়মনসিংহ মেডিকেল কলেজ হাসপাতাল",
    nameEn: "Mymensingh Medical College Hospital",
    type: "hospital",
    lat: 24.7422,
    lon: 90.4092,
    phone: "09166063",
    address: "Charpara, Mymensingh",
  },
  {
    id: "bogura_szmch",
    nameBn: "শহীদ জিয়াউর রহমান মেডিকেল কলেজ হাসপাতাল",
    nameEn: "Shaheed Ziaur Rahman Medical College Hospital",
    type: "hospital",
    lat: 24.8282,
    lon: 89.3526,
    phone: "05169965",
    address: "Silimpur, Bogura",
  },
  {
    id: "comilla_mch",
    nameBn: "কুমিল্লা মেডিকেল কলেজ হাসপাতাল",
    nameEn: "Cumilla Medical College Hospital",
    type: "hospital",
    lat: 23.4508,
    lon: 91.2016,
    phone: "08165562",
    address: "Kuchaitoli, Cumilla",
  },
];

/** Fetches live nearby hospitals/clinics/pharmacies from OpenStreetMap Overpass API. */
export async function fetchLiveOsmFacilities(
  lat: number,
  lon: number,
  radiusMeters = 15000
): Promise<FacilityRecord[]> {
  const query = `[out:json][timeout:10];(node["amenity"~"^(hospital|clinic|doctors|pharmacy)$"](around:${radiusMeters},${lat},${lon});way["amenity"~"^(hospital|clinic|doctors|pharmacy)$"](around:${radiusMeters},${lat},${lon}););out center tags 40;`;
  const endpoints = [
    "https://overpass-api.de/api/interpreter",
    "https://overpass.kumi.systems/api/interpreter",
  ];

  for (const endpoint of endpoints) {
    try {
      const res = await fetch(endpoint, {
        method: "POST",
        headers: { "Content-Type": "application/x-www-form-urlencoded" },
        body: `data=${encodeURIComponent(query)}`,
      });
      if (!res.ok) continue;
      const json = (await res.json()) as {
        elements?: Array<{
          type?: string;
          id?: number;
          lat?: number;
          lon?: number;
          center?: { lat?: number; lon?: number };
          tags?: Record<string, string>;
        }>;
      };
      const items: FacilityRecord[] = [];
      for (const el of json.elements ?? []) {
        const tags = el.tags;
        if (!tags || !el.id) continue;
        const name = tags.name?.trim() || "";
        const nameBn = tags["name:bn"]?.trim() || name;
        const nameEn = tags["name:en"]?.trim() || name;
        if (!nameBn && !nameEn) continue;
        const fLat = el.lat ?? el.center?.lat;
        const fLon = el.lon ?? el.center?.lon;
        if (typeof fLat !== "number" || typeof fLon !== "number") continue;

        const amenity = (tags.amenity ?? "").toLowerCase();
        const type: FacilityType =
          amenity === "hospital"
            ? "hospital"
            : amenity === "pharmacy"
              ? "pharmacy"
              : "clinic";

        const addrParts = [
          tags["addr:full"],
          tags["addr:street"],
          tags["addr:suburb"],
          tags["addr:city"],
          tags["addr:district"],
        ].filter((v): v is string => Boolean(v && v.trim()));

        items.push({
          id: `osm_${el.type ?? "node"}_${el.id}`,
          nameBn: nameBn || nameEn,
          nameEn: nameEn || nameBn,
          type,
          lat: fLat,
          lon: fLon,
          phone:
            tags.phone?.trim() ||
            tags["contact:phone"]?.trim() ||
            tags["contact:mobile"]?.trim() ||
            "",
          address: Array.from(new Set(addrParts)).join(", "),
        });
      }
      return items;
    } catch {
      // Try fallback mirror
    }
  }
  return [];
}
