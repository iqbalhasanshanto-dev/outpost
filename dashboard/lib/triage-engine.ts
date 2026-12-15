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

/** Exact 9 WHO-aligned deterministic danger-sign rules from RedFlagEngine. */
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
];

export const SYMPTOM_OPTIONS = [
  { id: "fever", labelBn: "জ্বর", labelEn: "Fever", emoji: "🌡️" },
  {
    id: "breathing",
    labelBn: "কাশি বা শ্বাসকষ্ট",
    labelEn: "Cough / Breathing",
    emoji: "💨",
  },
  { id: "chest_pain", labelBn: "বুকে তীব্র ব্যথা", labelEn: "Chest pain", emoji: "❤️" },
  { id: "bleeding", labelBn: "রক্তক্ষরণ", labelEn: "Bleeding", emoji: "🩸" },
  { id: "stomach", labelBn: "পেটে তীব্র ব্যথা", labelEn: "Stomach pain", emoji: "😣" },
  {
    id: "headache",
    labelBn: "তীব্র মাথা ব্যথা",
    labelEn: "Severe headache",
    emoji: "🧠",
  },
  {
    id: "diarrhea",
    labelBn: "বমি বা পাতলা পায়খানা",
    labelEn: "Vomiting / Diarrhea",
    emoji: "💧",
  },
  {
    id: "pregnancy",
    labelBn: "গর্ভকালীন সমস্যা",
    labelEn: "Pregnancy concern",
    emoji: "🤰",
  },
  { id: "injury", labelBn: "আঘাত", labelEn: "Injury / trauma", emoji: "🩹" },
  {
    id: "dizziness",
    labelBn: "মাথা ঘোরা বা অজ্ঞান",
    labelEn: "Dizziness / faint",
    emoji: "😵",
  },
  { id: "rash", labelBn: "ত্বকে ফুসকুড়ি", labelEn: "Skin rash", emoji: "🔴" },
  { id: "other", labelBn: "অন্যান্য লক্ষণ", labelEn: "Other symptom", emoji: "•••" },
] as const;

export function getApplicableRedFlags(
  forWhom: ForWhom,
  symptoms: string[]
): RedFlagRule[] {
  const isPregnantContext =
    forWhom === "pregnant" || symptoms.includes("pregnancy");
  return RED_FLAG_RULES.filter((rule) => {
    if (!rule.applicableForWhom) return true;
    if (rule.applicableForWhom === forWhom) return true;
    if (isPregnantContext && rule.applicableForWhom === "pregnant") return true;
    return false;
  });
}

/** Deterministic offline triage evaluation matching Flutter RedFlagEngine + TriageService. */
export function evaluateWebTriage(input: {
  forWhom: ForWhom;
  symptoms: string[];
  duration: SymptomDuration;
  severity: SymptomSeverity;
  dangerSigns: string[];
  unsureDangerSigns: boolean;
}): WebTriageResult {
  const { forWhom, symptoms, duration, severity, dangerSigns, unsureDangerSigns } =
    input;

  const allFlags = new Set<string>([...symptoms, ...dangerSigns]);
  const isPregnantContext =
    forWhom === "pregnant" || symptoms.includes("pregnancy");

  if (symptoms.includes("chest_pain")) allFlags.add("chest_pain_or_pressure");
  if (symptoms.includes("breathing") && severity === "severe") {
    allFlags.add("severe_difficulty_breathing");
  }
  if (symptoms.includes("bleeding") && severity === "severe") {
    allFlags.add("uncontrolled_bleeding");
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

  // Layer 1: Deterministic 9-rule WHO RedFlagEngine (locked — cannot be downgraded)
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
        triggeredRedFlags: Array.from(
          new Set([...dangerSigns, rule.id])
        ),
      };
    }
  }

  // Layer 2: Uncertainty & safe escalation
  if (unsureDangerSigns) {
    const escalatedLevel: TriageLevel =
      severity === "severe" || isPregnantContext
        ? "emergency"
        : "seeClinicianToday";
    return {
      level: escalatedLevel,
      reasonBn:
        escalatedLevel === "emergency"
          ? "লক্ষণ বা বিপদচিহ্ন সম্পর্কে অনিশ্চয়তা থাকায় সর্বোচ্চ সতর্কতা হিসেবে অবিলম্বে জরুরি স্বাস্থ্যকেন্দ্রে যাওয়ার পরামর্শ দেওয়া হচ্ছে।"
          : "বিপদচিহ্ন সম্পর্কে নিশ্চিত না হওয়ায় নিরাপত্তার জন্য আজই একজন চিকিৎসক দেখানোর পরামর্শ দেওয়া হচ্ছে এবং কেসটি পর্যালোচনার জন্য চিহ্নিত করা হয়েছে।",
      reasonEn:
        escalatedLevel === "emergency"
          ? "Because danger signs are uncertain alongside high-risk factors, Outpost escalates to immediate emergency care as a precaution."
          : "Because danger signs are uncertain, Outpost safely escalates to seeing a clinician today and flags this case for clinician review.",
      guidelineSource: "WHO Primary Care Clinical Guidelines",
      sectionCitation: "Section 1.4: Uncertainty and Safe Escalation",
      ruleLocked: escalatedLevel === "emergency",
      needsClinicianReview: true,
      triggeredRedFlags: ["unsure_danger_signs"],
    };
  }

  // Layer 3: Severity / Duration / Maternal / Pediatric clinical rules
  if (
    severity === "severe" ||
    severity === "moderate" ||
    duration === "threePlusDays" ||
    isPregnantContext ||
    (forWhom === "child" &&
      (symptoms.includes("fever") ||
        symptoms.includes("breathing") ||
        symptoms.includes("diarrhea")))
  ) {
    return {
      level: "seeClinicianToday",
      reasonBn:
        "লক্ষণের তীব্রতা, স্থায়িত্বকাল বা ঝুঁকির ধরন বিবেচনায় আজকের মধ্যেই নিকটস্থ ক্লিনিক বা চিকিৎসকের কাছে সরাসরি মূল্যায়ন করা প্রয়োজন।",
      reasonEn:
        "Based on symptom severity, duration, or patient risk profile, an in-person clinical evaluation at a nearby clinic or health complex is recommended today.",
      guidelineSource:
        forWhom === "child"
          ? "WHO Integrated Management of Childhood Illness (IMCI)"
          : isPregnantContext
            ? "WHO Managing Complications in Pregnancy and Childbirth (MCPC)"
            : "WHO Primary Care Clinical Guidelines",
      sectionCitation:
        forWhom === "child"
          ? "Step 2: Same-Day Pediatric Clinical Assessment"
          : isPregnantContext
            ? "Section S-2: Antenatal Clinical Review"
            : "Section 2.1: Persistent or Moderate Symptom Evaluation",
      ruleLocked: false,
      needsClinicianReview: severity === "severe" || isPregnantContext,
      triggeredRedFlags: [],
    };
  }

  // Layer 4: Safe Home Care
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
  fever: ["জ্বর", "গা গরম", "fever", "temperature", "chills"],
  breathing: ["কাশি", "শ্বাসকষ্ট", "সর্দি", "cough", "breathing", "throat", "cold"],
  chest_pain: ["বুকে ব্যথা", "বুকে চাপ", "chest pain", "chest pressure"],
  bleeding: ["রক্তক্ষরণ", "রক্তপাত", "রক্ত পড়", "রক্ত বের", "রক্ত", "bleeding", "blood"],
  stomach: ["পেটে ব্যথা", "পেট ব্যথা", "পেট খারাপ", "stomach", "abdominal", "belly"],
  headache: ["মাথা ব্যথা", "মাথাব্যথা", "headache", "migraine"],
  diarrhea: ["বমি", "পাতলা পায়খানা", "ডায়রিয়া", "vomit", "diarrhea"],
  pregnancy: ["গর্ভ", "গর্ভবতী", "pregnant", "pregnancy"],
  injury: ["আঘাত", "ইনজুরি", "কেটে গেছে", "হাত কেটে", "কাটা", "চোট", "injury", "wound", "cut"],
  dizziness: ["মাথা ঘোরা", "মাথা ঘুরছে", "অজ্ঞান", "dizzy", "faint"],
  rash: ["ফুসকুড়ি", "চুলকানি", "rash", "itching"],
};

export function extractSymptomsFromVoice(transcript: string): string[] {
  const normalized = transcript.trim().toLowerCase();
  if (!normalized) return [];
  const matched: string[] = [];
  for (const [id, terms] of Object.entries(VOICE_KEYWORDS)) {
    if (terms.some((term) => normalized.includes(term))) {
      matched.push(id);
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
    phone: "01800000102",
    address: "Kalikapur, Manda, Naogaon",
  },
  {
    id: "kusumba_usc",
    nameBn: "কুসুম্বা ইউনিয়ন স্বাস্থ্য ও পরিবার কল্যাণ কেন্দ্র",
    nameEn: "Kusumba Union Health & Family Welfare Center",
    type: "clinic",
    lat: 24.7492,
    lon: 88.6974,
    phone: "01700000103",
    address: "Kusumba, Manda, Naogaon",
  },
  {
    id: "jonoseba_pharmacy",
    nameBn: "জনসেবা ফার্মেসি",
    nameEn: "Jonoseba Pharmacy",
    type: "pharmacy",
    lat: 24.7712,
    lon: 88.6841,
    phone: "01900000105",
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
    phone: "01711000302",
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
    phone: "01711000202",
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
