"use client";

import React, { useCallback, useEffect, useMemo, useRef, useState } from "react";
import Link from "next/link";
import {
  IconCheck,
  IconChevronDown,
  IconChevronLeft,
  IconChild,
  IconHospital,
  IconLock,
  IconMaternal,
  IconMic,
  IconPhone,
  IconPin,
  IconShield,
  IconStop,
  IconSync,
  IconUser,
  SymptomIcon,
} from "@/components/icons";
import { TriageBadge } from "@/components/triage-badge";
import type { CaseItem, ForWhom } from "@/lib/api";
import {
  getDemoPatientCases,
  saveDemoPatientCase,
  syncDemoPendingCases,
} from "@/lib/demo-store";
import {
  BUNDLED_FACILITIES,
  DEFAULT_CENTER,
  SYMPTOM_OPTIONS,
  evaluateWebTriage,
  extractSymptomsFromVoice,
  fetchLiveOsmFacilities,
  getApplicableRedFlags,
  sortFacilitiesNearby,
  type AppLanguage,
  type FacilityRecord,
  type FacilityType,
  type SymptomDuration,
  type SymptomSeverity,
  type WebTriageResult,
} from "@/lib/triage-engine";

type AppScreen =
  | "splash"
  | "who"
  | "symptoms"
  | "followup"
  | "result"
  | "facilities"
  | "history";

type FacilityFilter = "all" | FacilityType;

const TEST_LOCATIONS = [
  { id: "manda", labelBn: "মান্দা, নওগাঁ", labelEn: "Manda, Naogaon", lat: 24.7697, lon: 88.6852 },
  { id: "chapai", labelBn: "চাঁপাইনবাবগঞ্জ", labelEn: "Chapainawabganj", lat: 24.5965, lon: 88.2775 },
  { id: "rajshahi", labelBn: "রাজশাহী", labelEn: "Rajshahi", lat: 24.3716, lon: 88.5877 },
  { id: "dhaka", labelBn: "ঢাকা", labelEn: "Dhaka", lat: 23.7484, lon: 90.3821 },
  { id: "chattogram", labelBn: "চট্টগ্রাম", labelEn: "Chattogram", lat: 22.3591, lon: 91.8307 },
  { id: "sylhet", labelBn: "সিলেট", labelEn: "Sylhet", lat: 24.9012, lon: 91.8535 },
] as const;

interface SpeechRecognitionAlternativeLike {
  transcript: string;
}
interface SpeechRecognitionResultLike {
  0: SpeechRecognitionAlternativeLike;
}
interface SpeechRecognitionEventLike {
  results: ArrayLike<SpeechRecognitionResultLike>;
}
interface SpeechRecognitionLike {
  lang: string;
  interimResults: boolean;
  maxAlternatives: number;
  onresult: ((event: SpeechRecognitionEventLike) => void) | null;
  onerror: ((event: { error: string }) => void) | null;
  onend: (() => void) | null;
  start: () => void;
  stop: () => void;
}

/**
 * Interactive Outpost Patient Triage Web App.
 * Runs 100% client-side with zero emojis, unified clinical SVG icons,
 * offline mode simulation, bilingual intake, local facility routing,
 * and shared localStorage sync with the Clinician Portal.
 */
export function PatientTriageApp() {
  const [lang, setLang] = useState<AppLanguage>("en");
  const [offlineMode, setOfflineMode] = useState(false);
  const [screen, setScreen] = useState<AppScreen>("splash");
  const [returnScreen, setReturnScreen] = useState<AppScreen>("splash");

  const [forWhom, setForWhom] = useState<ForWhom>("myself");
  const [symptoms, setSymptoms] = useState<string[]>([]);
  const [followUpStep, setFollowUpStep] = useState<0 | 1 | 2>(0);
  const [duration, setDuration] = useState<SymptomDuration>("today");
  const [severity, setSeverity] = useState<SymptomSeverity>("mild");
  const [dangerSigns, setDangerSigns] = useState<string[]>([]);
  const [unsureDangerSigns, setUnsureDangerSigns] = useState(false);
  const [isYoungInfant, setIsYoungInfant] = useState(false);
  const [result, setResult] = useState<WebTriageResult | null>(null);
  const [activeCaseId, setActiveCaseId] = useState<string | null>(null);
  const [auditOpen, setAuditOpen] = useState(false);
  const [call999Open, setCall999Open] = useState(false);

  const [voiceLang, setVoiceLang] = useState<AppLanguage>("en");
  const [isListening, setIsListening] = useState(false);
  const [voiceTranscript, setVoiceTranscript] = useState("");
  const [voiceNotice, setVoiceNotice] = useState<string | null>(null);
  const recognitionRef = useRef<SpeechRecognitionLike | null>(null);

  const [origin, setOrigin] = useState<{
    lat: number;
    lon: number;
    labelBn: string;
    labelEn: string;
    isGps: boolean;
  }>({
    lat: DEFAULT_CENTER.lat,
    lon: DEFAULT_CENTER.lon,
    labelBn: DEFAULT_CENTER.labelBn,
    labelEn: DEFAULT_CENTER.labelEn,
    isGps: false,
  });
  const [facilityFilter, setFacilityFilter] = useState<FacilityFilter>("all");
  const [liveOsmFacilities, setLiveOsmFacilities] = useState<FacilityRecord[]>([]);
  const [loadingFacilities, setLoadingFacilities] = useState(false);
  const [gpsStatus, setGpsStatus] = useState<string | null>(null);

  const [historyCases, setHistoryCases] = useState<CaseItem[]>([]);
  const [syncMessage, setSyncMessage] = useState<string | null>(null);

  const isBn = lang === "bn";

  const refreshHistory = useCallback(() => {
    setHistoryCases(getDemoPatientCases());
  }, []);

  useEffect(() => {
    refreshHistory();
  }, [refreshHistory]);

  const navigateTo = useCallback((next: AppScreen, step?: 0 | 1 | 2) => {
    setScreen(next);
    if (typeof step === "number") {
      setFollowUpStep(step);
    }
    if (typeof window !== "undefined") {
      window.history.pushState({ appScreen: next, followUpStep: step ?? 0 }, "");
    }
  }, []);

  const openSecondaryScreen = useCallback(
    (target: "facilities" | "history") => {
      if (screen !== "facilities" && screen !== "history") {
        setReturnScreen(screen);
      }
      if (target === "history") {
        refreshHistory();
      }
      navigateTo(target);
    },
    [screen, refreshHistory, navigateTo]
  );

  useEffect(() => {
    if (typeof window === "undefined") return;
    window.history.replaceState({ appScreen: "splash", followUpStep: 0 }, "");
    const handlePopState = (event: PopStateEvent) => {
      const state = event.state as { appScreen?: AppScreen; followUpStep?: 0 | 1 | 2 } | null;
      if (state?.appScreen) {
        setScreen(state.appScreen);
        if (typeof state.followUpStep === "number") {
          setFollowUpStep(state.followUpStep);
        }
      } else {
        setScreen("splash");
      }
    };
    window.addEventListener("popstate", handlePopState);
    return () => window.removeEventListener("popstate", handlePopState);
  }, []);

  const pendingCount = useMemo(
    () => historyCases.filter((c) => c.sync_status !== "synced").length,
    [historyCases]
  );

  const applicableFlags = useMemo(
    () => getApplicableRedFlags(forWhom, symptoms),
    [forWhom, symptoms]
  );

  const loadFacilitiesForOrigin = useCallback(
    async (lat: number, lon: number, isOffline: boolean) => {
      if (isOffline) {
        setLiveOsmFacilities([]);
        return;
      }
      setLoadingFacilities(true);
      try {
        const fetched = await fetchLiveOsmFacilities(lat, lon, 15000);
        setLiveOsmFacilities(fetched);
      } finally {
        setLoadingFacilities(false);
      }
    },
    []
  );

  useEffect(() => {
    if (screen === "facilities") {
      void loadFacilitiesForOrigin(origin.lat, origin.lon, offlineMode);
    }
  }, [screen, origin.lat, origin.lon, offlineMode, loadFacilitiesForOrigin]);

  const nearbyFacilities = useMemo(() => {
    const merged: FacilityRecord[] = [
      ...liveOsmFacilities,
      ...BUNDLED_FACILITIES,
    ];
    const sorted = sortFacilitiesNearby(merged, origin.lat, origin.lon, 50);
    if (facilityFilter === "all") return sorted;
    return sorted.filter((f) => f.type === facilityFilter);
  }, [liveOsmFacilities, origin.lat, origin.lon, facilityFilter]);

  function resetAssessment(nextScreen: AppScreen = "who") {
    setForWhom("myself");
    setSymptoms([]);
    setFollowUpStep(0);
    setDuration("today");
    setSeverity("mild");
    setDangerSigns([]);
    setUnsureDangerSigns(false);
    setIsYoungInfant(false);
    setResult(null);
    setActiveCaseId(null);
    setAuditOpen(false);
    setVoiceTranscript("");
    setVoiceNotice(null);
    setSyncMessage(null);
    navigateTo(nextScreen);
  }

  function runTriageAndSave(params: {
    who: ForWhom;
    selectedSymptoms: string[];
    dur: SymptomDuration;
    sev: SymptomSeverity;
    flags: string[];
    unsure: boolean;
    youngInfant?: boolean;
  }) {
    const evaluated = evaluateWebTriage({
      forWhom: params.who,
      symptoms: params.selectedSymptoms,
      duration: params.dur,
      severity: params.sev,
      dangerSigns: params.flags,
      unsureDangerSigns: params.unsure,
      isYoungInfant: params.youngInfant ?? false,
    });

    const newId = `case-web-${Date.now()}`;
    const durationLabel =
      params.dur === "today"
        ? "Today"
        : params.dur === "oneToTwoDays"
          ? "1–2 days"
          : "3+ days";

    const caseRecord: CaseItem = {
      id: newId,
      created_at: new Date().toISOString(),
      for_whom: params.who,
      symptoms_json: JSON.stringify(params.selectedSymptoms),
      answers_json: JSON.stringify({
        duration: durationLabel,
        severity: params.sev,
        dangerSigns: evaluated.triggeredRedFlags,
        isYoungInfant: params.youngInfant ?? false,
      }),
      red_flags_json: JSON.stringify(evaluated.triggeredRedFlags),
      original_level: evaluated.level,
      level: evaluated.level,
      reason: evaluated.reasonEn,
      citation: `${evaluated.guidelineSource} — ${evaluated.sectionCitation}`,
      needs_review: evaluated.needsClinicianReview,
      sync_status: "pending",
      clinician_decision: null,
      clinician_note: null,
      reviewed_at: null,
    };

    saveDemoPatientCase(caseRecord);
    refreshHistory();
    setResult(evaluated);
    setActiveCaseId(newId);
    setAuditOpen(evaluated.ruleLocked);
    setSyncMessage(null);
    navigateTo("result");
  }

  function runPresetDemo(preset: "emergency" | "maternal" | "homecare") {
    if (preset === "emergency") {
      setForWhom("child");
      setSymptoms(["fever"]);
      setDuration("oneToTwoDays");
      setSeverity("severe");
      setDangerSigns(["unable_to_drink_or_breastfeed"]);
      setUnsureDangerSigns(false);
      runTriageAndSave({
        who: "child",
        selectedSymptoms: ["fever"],
        dur: "oneToTwoDays",
        sev: "severe",
        flags: ["unable_to_drink_or_breastfeed"],
        unsure: false,
      });
    } else if (preset === "maternal") {
      setForWhom("pregnant");
      setSymptoms(["headache", "dizziness"]);
      setDuration("oneToTwoDays");
      setSeverity("moderate");
      setDangerSigns([]);
      setUnsureDangerSigns(true);
      runTriageAndSave({
        who: "pregnant",
        selectedSymptoms: ["headache", "dizziness"],
        dur: "oneToTwoDays",
        sev: "moderate",
        flags: [],
        unsure: true,
      });
    } else {
      setForWhom("myself");
      setSymptoms(["fever", "breathing"]);
      setDuration("today");
      setSeverity("mild");
      setDangerSigns([]);
      setUnsureDangerSigns(false);
      runTriageAndSave({
        who: "myself",
        selectedSymptoms: ["fever", "breathing"],
        dur: "today",
        sev: "mild",
        flags: [],
        unsure: false,
      });
    }
  }

  function toggleSymptom(id: string) {
    setSymptoms((prev) =>
      prev.includes(id) ? prev.filter((item) => item !== id) : [...prev, id]
    );
  }

  function toggleDangerSign(id: string) {
    setUnsureDangerSigns(false);
    setDangerSigns((prev) =>
      prev.includes(id) ? prev.filter((item) => item !== id) : [...prev, id]
    );
  }

  function handleVoiceToggle() {
    if (isListening && recognitionRef.current) {
      recognitionRef.current.stop();
      setIsListening(false);
      return;
    }

    const w = window as unknown as {
      SpeechRecognition?: new () => SpeechRecognitionLike;
      webkitSpeechRecognition?: new () => SpeechRecognitionLike;
    };
    const SpeechRec = w.SpeechRecognition || w.webkitSpeechRecognition;

    if (!SpeechRec) {
      setVoiceNotice(
        isBn
          ? "এই ব্রাউজারে ভয়েস ইনপুট সমর্থিত নয় — নিচের লক্ষণ কার্ডগুলোতে ট্যাপ করুন।"
          : "Web Speech API is unavailable in this browser. Select symptom cards below."
      );
      return;
    }

    setVoiceNotice(null);
    const recognition = new SpeechRec();
    recognition.lang = voiceLang === "bn" ? "bn-BD" : "en-US";
    recognition.interimResults = false;
    recognition.maxAlternatives = 1;

    recognition.onresult = (event) => {
      const spoken = event.results[0]?.[0]?.transcript ?? "";
      setVoiceTranscript(spoken);
      const matched = extractSymptomsFromVoice(spoken);
      if (matched.length > 0) {
        setSymptoms((prev) => Array.from(new Set([...prev, ...matched])));
        setVoiceNotice(
          isBn
            ? `শনাক্ত হয়েছে: "${spoken}" — সংশ্লিষ্ট লক্ষণ নির্বাচন করা হয়েছে।`
            : `Detected: "${spoken}" — matching symptoms selected.`
        );
      } else {
        setVoiceNotice(
          isBn
            ? `শোনা গেছে: "${spoken}" — নিচ থেকে সঠিক লক্ষণ কার্ডটি বেছে নিন।`
            : `Heard: "${spoken}" — select the closest symptom card below.`
        );
      }
    };

    recognition.onerror = () => {
      setVoiceNotice(
        isBn
          ? "মাইক্রোফোন অনুমতি বা নেটওয়ার্ক পাওয়া যায়নি — নিচের লক্ষণ কার্ডগুলো ব্যবহার করুন।"
          : "Microphone permission unavailable — select symptom cards below."
      );
      setIsListening(false);
    };

    recognition.onend = () => {
      setIsListening(false);
    };

    recognitionRef.current = recognition;
    setIsListening(true);
    recognition.start();
  }

  function handleSyncNow() {
    if (offlineMode) {
      setSyncMessage(
        isBn
          ? "অফলাইন মোড চালু আছে। সিঙ্ক করতে উপরের টগল থেকে অনলাইন মোডে যান।"
          : "Offline mode is active. Switch back online above to sync pending cases."
      );
      return;
    }
    const uploaded = syncDemoPendingCases();
    refreshHistory();
    setSyncMessage(
      uploaded > 0
        ? isBn
          ? `${uploaded}টি কেস ক্লিনিশিয়ান পোর্টালে সিঙ্ক হয়েছে।`
          : `Synced ${uploaded} case${uploaded > 1 ? "s" : ""} to the Clinician Portal.`
        : isBn
          ? "সব কেস আগেই সিঙ্ক করা আছে।"
          : "All cases are already synced with the Clinician Portal."
    );
  }

  function handleUseMyGps() {
    if (typeof navigator === "undefined" || !navigator.geolocation) {
      setGpsStatus(
        isBn
          ? "এই ব্রাউজারে GPS সমর্থিত নয়।"
          : "Geolocation is not supported in this browser."
      );
      return;
    }
    setGpsStatus(
      isBn ? "আপনার অবস্থান খোঁজা হচ্ছে..." : "Detecting your location..."
    );
    navigator.geolocation.getCurrentPosition(
      (pos) => {
        setOrigin({
          lat: pos.coords.latitude,
          lon: pos.coords.longitude,
          labelBn: `লাইভ GPS (${pos.coords.latitude.toFixed(3)}, ${pos.coords.longitude.toFixed(3)})`,
          labelEn: `Live GPS (${pos.coords.latitude.toFixed(3)}, ${pos.coords.longitude.toFixed(3)})`,
          isGps: true,
        });
        setGpsStatus(null);
      },
      () => {
        setGpsStatus(
          isBn
            ? "লোকেশন অনুমতি পাওয়া যায়নি। নিচে যেকোনো জেলা নির্বাচন করুন।"
            : "Location permission denied. Pick a Bangladesh district below to preview local routing."
        );
      },
      { enableHighAccuracy: false, timeout: 10000 }
    );
  }

  const activeCaseSynced = useMemo(() => {
    if (!activeCaseId) return false;
    return (
      historyCases.find((c) => c.id === activeCaseId)?.sync_status === "synced"
    );
  }, [activeCaseId, historyCases]);

  return (
    <div className="mx-auto max-w-6xl px-4 py-6 sm:px-6">
      {/* Direct product header + environment controls */}
      <div className="mb-6 flex flex-col gap-4 border-b border-[#E5E5E5] pb-5 md:flex-row md:items-end md:justify-between">
        <div>
          <h1 className="text-2xl font-semibold tracking-tight text-[#171717] sm:text-3xl">
            {isBn
              ? "ইন্টারনেট ছাড়াই WHO প্রাথমিক স্বাস্থ্য ট্রায়াজ"
              : "Offline WHO clinical triage for rural Bangladesh"}
          </h1>
          <p className="mt-2 max-w-2xl text-sm text-[#525252]">
            {isBn
              ? "৯টি নির্ধারিত WHO বিপদচিহ্ন নিয়ম, নিকটস্থ স্বাস্থ্যকেন্দ্র এবং ক্লিনিশিয়ান রিভিউ সিঙ্ক—সম্পূর্ণ ব্রাউজারেই যাচাই করুন।"
              : "Deterministic 9-rule WHO emergency screening, 50 km local facility routing, and store-and-forward clinician review"}
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          <button
            type="button"
            onClick={() => setOfflineMode((prev) => !prev)}
            className={`inline-flex items-center gap-2 rounded-xl border px-3 py-2 text-xs font-semibold transition-colors duration-150 ${
              offlineMode
                ? "border-[#825500] bg-[#FFF0D2] text-[#825500]"
                : "border-[#226C39]/30 bg-[#E7F4E9] text-[#226C39]"
            }`}
          >
            <span
              className={`h-2 w-2 rounded-full ${
                offlineMode ? "bg-[#825500]" : "bg-[#226C39]"
              }`}
            />
            {offlineMode
              ? isBn
                ? "অফলাইন মোড চালু"
                : "Offline mode: On"
              : isBn
                ? "অনলাইন · সিঙ্ক প্রস্তুত"
                : "Online · Ready to sync"}
          </button>

          <button
            type="button"
            onClick={() => {
              const next = lang === "bn" ? "en" : "bn";
              setLang(next);
              setVoiceLang(next);
            }}
            className="rounded-xl border border-[#E5E5E5] bg-white px-3 py-2 text-xs font-semibold text-[#006B60] transition-colors duration-150 hover:bg-[#EEF6F5]"
          >
            {isBn ? "English" : "বাংলা"}
          </button>
        </div>
      </div>

      {/* Main Split Layout */}
      <div className="grid grid-cols-1 gap-6 lg:grid-cols-12">
        {/* Interactive Patient Triage Workspace */}
        <div className="lg:col-span-8">
          <div className="overflow-hidden rounded-2xl border border-[#E5E5E5] bg-white shadow-[0_1px_2px_rgba(0,0,0,0.04)]">
            {/* Workspace Sub-Navigation */}
            <div className="flex items-center justify-between border-b border-[#E5E5E5] bg-[#FAFAFA] px-5 py-3">
              <div className="flex items-center gap-3">
                <button
                  type="button"
                  onClick={() => navigateTo("splash")}
                  className="text-sm font-semibold tracking-tight text-[#006B60]"
                >
                  outpost
                </button>
                <span
                  className={`rounded-md px-2 py-1 text-xs font-medium ${
                    offlineMode
                      ? "bg-[#FFF0D2] text-[#825500]"
                      : "bg-[#E7F4E9] text-[#226C39]"
                  }`}
                >
                  {offlineMode
                    ? isBn
                      ? "অফলাইন"
                      : "Offline"
                    : isBn
                      ? "অনলাইন"
                      : "Online"}
                </span>
              </div>

              <div className="flex items-center gap-1">
                <button
                  type="button"
                  onClick={() => navigateTo(result ? "result" : "who")}
                  className={`rounded-lg px-3 py-1 text-xs font-semibold transition-colors duration-150 ${
                    screen === "who" ||
                    screen === "symptoms" ||
                    screen === "followup" ||
                    screen === "result"
                      ? "bg-[#006B60] text-white"
                      : "text-[#525252] hover:bg-[#EEF6F5]"
                  }`}
                >
                  {isBn ? "ট্রায়াজ" : "Triage"}
                </button>
                <button
                  type="button"
                  onClick={() => openSecondaryScreen("facilities")}
                  className={`rounded-lg px-3 py-1 text-xs font-semibold transition-colors duration-150 ${
                    screen === "facilities"
                      ? "bg-[#006B60] text-white"
                      : "text-[#525252] hover:bg-[#EEF6F5]"
                  }`}
                >
                  {isBn ? "হাসপাতাল" : "Facilities"}
                </button>
                <button
                  type="button"
                  onClick={() => openSecondaryScreen("history")}
                  className={`rounded-lg px-3 py-1 text-xs font-semibold transition-colors duration-150 ${
                    screen === "history"
                      ? "bg-[#006B60] text-white"
                      : "text-[#525252] hover:bg-[#EEF6F5]"
                  }`}
                >
                  {isBn
                    ? `ইতিহাস (${historyCases.length})`
                    : `History (${historyCases.length})`}
                </button>
              </div>
            </div>

            {/* Screen Body */}
            <div className="p-5 sm:p-7">
              {/* 1. SPLASH SCREEN */}
              {screen === "splash" && (
                <div className="mx-auto max-w-lg py-4">
                  <div className="flex items-center gap-4">
                    <img
                      src="/outpost-logo.png"
                      alt="Outpost"
                      className="h-16 w-16 rounded-2xl border border-[#E5E5E5] object-cover"
                    />
                    <div>
                      <h2 className="text-2xl font-semibold tracking-tight text-[#171717]">
                        {isBn ? "আউটপোস্ট (Outpost)" : "Outpost"}
                      </h2>
                      <p className="mt-0.5 text-sm text-[#525252]">
                        {isBn
                          ? "WHO নির্দেশিকা-ভিত্তিক অফলাইন ট্রায়াজ"
                          : "WHO-aligned offline clinical triage"}
                      </p>
                    </div>
                  </div>

                  <p className="mt-5 text-sm leading-relaxed text-[#525252]">
                    {isBn
                      ? "কোনো ইন্টারনেট ছাড়াই জরুরি বিপদচিহ্ন শনাক্ত করুন, নিকটস্থ হাসপাতাল খুঁজুন এবং সংযোগ ফিরলে চিকিৎসকের পর্যালোচনার জন্য সিঙ্ক করুন।"
                      : "Screen for WHO emergency danger signs with zero internet connectivity, find verified facilities within 50 km, and sync flagged cases to a reviewing clinician once signal returns."}
                  </p>

                  <div className="mt-6 flex flex-wrap gap-3">
                    <button
                      type="button"
                      onClick={() => resetAssessment("who")}
                      className="rounded-xl bg-[#006B60] px-5 py-3 text-sm font-semibold text-white transition-colors duration-150 hover:bg-[#00584f]"
                    >
                      {isBn ? "স্বাস্থ্য যাচাই শুরু করুন" : "Start triage assessment"}
                    </button>
                    <button
                      type="button"
                      onClick={() => openSecondaryScreen("facilities")}
                      className="inline-flex items-center gap-2 rounded-xl border border-[#006B60] bg-white px-5 py-3 text-sm font-semibold text-[#006B60] transition-colors duration-150 hover:bg-[#EEF6F5]"
                    >
                      <IconHospital className="h-4 w-4" />
                      {isBn ? "নিকটস্থ হাসপাতাল দেখুন" : "Find nearest facility"}
                    </button>
                  </div>

                  <div className="mt-6 flex items-start gap-3 rounded-xl border border-[#E5E5E5] bg-[#FAFAFA] p-4 text-xs text-[#525252]">
                    <IconShield className="mt-0.5 h-4 w-4 shrink-0 text-[#006B60]" />
                    <div>
                      <p className="font-semibold text-[#171717]">
                        {isBn
                          ? "নিরাপত্তা ও গোপনীয়তা"
                          : "Clinical scope and safety boundary"}
                      </p>
                      <p className="mt-1 leading-relaxed">
                        {isBn
                          ? "আউটপোস্ট কখনোই রোগ নির্ণয় বা ওষুধের নাম/মাত্রা বলে না। জরুরি বিপদচিহ্ন নির্ধারিত ৯টি WHO নিয়মে লক করা থাকে।"
                          : "Outpost is a vignette-tested triage prototype (60/60 WHO vignettes, 0% under-triage). It never diagnoses conditions and never prescribes or names medications."}
                      </p>
                    </div>
                  </div>
                </div>
              )}

              {/* 2. WHO NEEDS CARE */}
              {screen === "who" && (
                <div>
                  <div className="mb-3 flex items-center justify-between">
                    <button
                      type="button"
                      onClick={() => navigateTo("splash")}
                      className="inline-flex items-center gap-2 rounded-lg border border-[#E5E5E5] bg-white px-3 py-2 text-xs font-semibold text-[#171717] transition-colors duration-150 hover:border-[#006B60] hover:bg-[#EEF6F5] hover:text-[#006B60]"
                    >
                      <IconChevronLeft className="h-3.5 w-3.5" />
                      {isBn ? "শুরুতে ফিরুন" : "Back to start"}
                    </button>
                  </div>

                  <h2 className="text-xl font-semibold text-[#171717]">
                    {isBn ? "কার জন্য সাহায্য চান?" : "Who needs care?"}
                  </h2>
                  <p className="mt-1 text-sm text-[#525252]">
                    {isBn
                      ? "সঠিক WHO নিয়ম চালু করতে একটি বেছে নিন"
                      : "Select a patient profile to activate age- and pregnancy-specific WHO rules"}
                  </p>

                  <div className="mt-5 space-y-3">
                    {(
                      [
                        {
                          id: "myself",
                          icon: <IconUser className="h-5 w-5 text-[#006B60]" />,
                          titleBn: "আমি (প্রাপ্তবয়স্ক)",
                          titleEn: "Myself (Adult)",
                          subBn: "সাধারণ ও জরুরি প্রাপ্তবয়স্ক ট্রায়াজ",
                          subEn: "WHO PEN & ETAT adult danger-sign screening",
                        },
                        {
                          id: "child",
                          icon: <IconChild className="h-5 w-5 text-[#006B60]" />,
                          titleBn: "আমার শিশু (৫ বছরের নিচে)",
                          titleEn: "My child (Infant or under 5)",
                          subBn: "WHO IMCI শিশু বিপদচিহ্ন যাচাই",
                          subEn: "Activates WHO IMCI pediatric danger signs",
                        },
                        {
                          id: "pregnant",
                          icon: <IconMaternal className="h-5 w-5 text-[#006B60]" />,
                          titleBn: "গর্ভবতী মা",
                          titleEn: "Someone pregnant",
                          subBn: "WHO MCPC মাতৃস্বাস্থ্য বিপদচিহ্ন যাচাই",
                          subEn: "Activates WHO MCPC obstetric & pre-eclampsia rules",
                        },
                      ] as const
                    ).map((opt) => (
                      <button
                        key={opt.id}
                        type="button"
                        onClick={() => {
                          setForWhom(opt.id);
                          navigateTo("symptoms");
                        }}
                        className={`flex w-full items-center justify-between rounded-xl border p-4 text-left transition-colors duration-150 ${
                          forWhom === opt.id
                            ? "border-[#006B60] bg-[#EEF6F5]"
                            : "border-[#E5E5E5] bg-white hover:border-[#006B60]/50 hover:bg-[#FAFAFA]"
                        }`}
                      >
                        <div className="flex items-center gap-4">
                          <span className="flex h-10 w-10 items-center justify-center rounded-lg border border-[#E5E5E5] bg-white">
                            {opt.icon}
                          </span>
                          <div>
                            <p className="text-sm font-semibold text-[#171717]">
                              {isBn ? opt.titleBn : opt.titleEn}
                            </p>
                            <p className="text-xs text-[#525252]">
                              {isBn ? opt.subBn : opt.subEn}
                            </p>
                          </div>
                        </div>
                        <span className="text-xs font-semibold text-[#006B60]">
                          {isBn ? "নির্বাচন" : "Select"}
                        </span>
                      </button>
                    ))}
                  </div>
                </div>
              )}

              {/* 3. SYMPTOM PICKER + VOICE INPUT */}
              {screen === "symptoms" && (
                <div>
                  <div className="flex items-center justify-between">
                    <button
                      type="button"
                      onClick={() => navigateTo("who")}
                      className="inline-flex items-center gap-2 rounded-lg border border-[#E5E5E5] bg-white px-3 py-2 text-xs font-semibold text-[#171717] transition-colors duration-150 hover:border-[#006B60] hover:bg-[#EEF6F5] hover:text-[#006B60]"
                    >
                      <IconChevronLeft className="h-3.5 w-3.5" />
                      {isBn ? "পেছনে যান" : "Back"}
                    </button>
                    <span className="rounded-md bg-[#EEF6F5] px-2 py-1 text-xs font-semibold text-[#006B60]">
                      {forWhom === "child"
                        ? isBn
                          ? "শিশু (IMCI)"
                          : "Child (IMCI)"
                        : forWhom === "pregnant"
                          ? isBn
                            ? "গর্ভবতী মা (MCPC)"
                            : "Pregnant (MCPC)"
                          : isBn
                            ? "প্রাপ্তবয়স্ক"
                            : "Adult"}
                    </span>
                  </div>

                  <h2 className="mt-3 text-xl font-semibold text-[#171717]">
                    {isBn ? "কী ধরনের লক্ষণ দেখা যাচ্ছে?" : "What symptoms are present?"}
                  </h2>
                  <p className="mt-1 text-sm text-[#525252]">
                    {isBn
                      ? "মুখে বলুন অথবা নিচ থেকে এক বা একাধিক লক্ষণ বেছে নিন"
                      : "Speak symptoms or select one or more cards below"}
                  </p>

                  {/* Voice Bar with Independent BN/EN Toggle */}
                  <div className="mt-4 flex flex-wrap items-center gap-2">
                    <button
                      type="button"
                      onClick={handleVoiceToggle}
                      className={`inline-flex flex-1 items-center justify-center gap-2 rounded-xl border px-4 py-2 text-xs font-semibold transition-colors duration-150 ${
                        isListening
                          ? "border-[#B3261E] bg-[#FCE9E7] text-[#B3261E]"
                          : "border-[#006B60]/30 bg-[#EEF6F5] text-[#006B60] hover:bg-[#d8ede8]"
                      }`}
                    >
                      {isListening ? (
                        <IconStop className="h-4 w-4" />
                      ) : (
                        <IconMic className="h-4 w-4" />
                      )}
                      <span>
                        {isListening
                          ? isBn
                            ? "শুনছে... থামতে ট্যাপ করুন"
                            : "Listening... tap to stop"
                          : isBn
                            ? `মুখে লক্ষণ বলুন (${voiceLang === "bn" ? "বাংলা" : "English"})`
                            : `Speak symptoms (${voiceLang === "bn" ? "বাংলা" : "English"})`}
                      </span>
                    </button>
                    <button
                      type="button"
                      onClick={() =>
                        setVoiceLang((prev) => (prev === "bn" ? "en" : "bn"))
                      }
                      className="rounded-xl border border-[#E5E5E5] bg-white px-3 py-2 text-xs font-semibold text-[#006B60] hover:bg-[#F4F4F5]"
                      title="Voice recognition language"
                    >
                      {voiceLang === "bn" ? "বাংলা" : "EN"}
                    </button>
                  </div>

                  {(voiceNotice || voiceTranscript) && (
                    <div className="mt-3 rounded-xl border border-[#825500]/20 bg-[#FFF8EB] px-3 py-2 text-xs text-[#825500]">
                      {voiceNotice || voiceTranscript}
                    </div>
                  )}

                  {/* 12 Symptom Cards with Unified Clinical Icons */}
                  <div className="mt-4 grid grid-cols-2 gap-3 sm:grid-cols-3">
                    {SYMPTOM_OPTIONS.map((opt) => {
                      const selected = symptoms.includes(opt.id);
                      return (
                        <button
                          key={opt.id}
                          type="button"
                          onClick={() => toggleSymptom(opt.id)}
                          className={`flex items-center gap-3 rounded-xl border p-3 text-left text-xs font-semibold transition-colors duration-150 ${
                            selected
                              ? "border-[#006B60] bg-[#EEF6F5] text-[#006B60]"
                              : "border-[#E5E5E5] bg-white text-[#171717] hover:border-[#006B60]/40"
                          }`}
                        >
                          <SymptomIcon
                            id={opt.id}
                            className={`h-4 w-4 shrink-0 ${
                              selected ? "text-[#006B60]" : "text-[#525252]"
                            }`}
                          />
                          <span className="leading-snug">
                            {isBn ? opt.labelBn : opt.labelEn}
                          </span>
                        </button>
                      );
                    })}
                  </div>

                  <div className="mt-5 flex items-center justify-between gap-3 border-t border-[#E5E5E5]/70 pt-4">
                    <button
                      type="button"
                      onClick={() => navigateTo("who")}
                      className="inline-flex items-center gap-2 rounded-xl border border-[#E5E5E5] bg-white px-4 py-2 text-sm font-semibold text-[#171717] transition-colors duration-150 hover:border-[#006B60] hover:bg-[#EEF6F5] hover:text-[#006B60]"
                    >
                      <IconChevronLeft className="h-4 w-4" />
                      {isBn ? "আগের ধাপ" : "Previous"}
                    </button>
                    <button
                      type="button"
                      disabled={symptoms.length === 0}
                      onClick={() => navigateTo("followup", 0)}
                      className="rounded-xl bg-[#006B60] px-5 py-2 text-sm font-semibold text-white transition-colors duration-150 hover:bg-[#00584f] disabled:cursor-not-allowed disabled:opacity-50"
                    >
                      {isBn ? "পরবর্তী ধাপ" : "Continue"}
                    </button>
                  </div>
                </div>
              )}

              {/* 4. 3-STEP FOLLOW-UP */}
              {screen === "followup" && (
                <div>
                  <div className="flex items-center justify-between">
                    <button
                      type="button"
                      onClick={() => {
                        if (followUpStep > 0) {
                          setFollowUpStep((followUpStep - 1) as 0 | 1 | 2);
                        } else {
                          navigateTo("symptoms");
                        }
                      }}
                      className="inline-flex items-center gap-2 rounded-lg border border-[#E5E5E5] bg-white px-3 py-2 text-xs font-semibold text-[#171717] transition-colors duration-150 hover:border-[#006B60] hover:bg-[#EEF6F5] hover:text-[#006B60]"
                    >
                      <IconChevronLeft className="h-3.5 w-3.5" />
                      {isBn ? "পেছনে যান" : "Back"}
                    </button>
                    <span className="text-xs font-semibold text-[#525252]">
                      {isBn
                        ? `ধাপ ${followUpStep + 1} / ৩`
                        : `Step ${followUpStep + 1} of 3`}
                    </span>
                  </div>

                  <div className="mt-2 h-1.5 w-full overflow-hidden rounded-full bg-[#EEF6F5]">
                    <div
                      className="h-full rounded-full bg-[#006B60] transition-[width] duration-200"
                      style={{ width: `${((followUpStep + 1) / 3) * 100}%` }}
                    />
                  </div>

                  {followUpStep === 0 && (
                    <div className="mt-5">
                      {forWhom === "child" && (
                        <div
                          className={`mb-5 rounded-xl border p-4 ${
                            isYoungInfant
                              ? "border-[#B3261E] bg-[#FCE9E7]/80"
                              : "border-[#006B60]/30 bg-[#EEF6F5]"
                          }`}
                        >
                          <p
                            className={`text-sm font-semibold ${
                              isYoungInfant ? "text-[#B3261E]" : "text-[#171717]"
                            }`}
                          >
                            {isBn
                              ? "শিশুর বয়স কি ২ মাসের কম?"
                              : "Is the child under 2 months old?"}
                          </p>
                          <p className="mt-0.5 text-xs text-[#525252]">
                            {isBn
                              ? "নবজাতক বা ২ মাসের কম বয়সী শিশুর জন্য WHO IMCI বিশেষ সতর্কতা নিয়ম চালু হবে।"
                              : "Activates WHO IMCI Young Infant (0–2 months) emergency protocol"}
                          </p>
                          <div className="mt-3 flex gap-2">
                            <button
                              type="button"
                              onClick={() => setIsYoungInfant(true)}
                              className={`flex-1 rounded-lg border px-3 py-2 text-xs font-semibold transition-colors duration-150 ${
                                isYoungInfant
                                  ? "border-[#B3261E] bg-[#B3261E] text-white"
                                  : "border-[#E5E5E5] bg-white text-[#171717] hover:border-[#B3261E]"
                              }`}
                            >
                              {isBn ? "হ্যাঁ (< ২ মাস)" : "Yes (< 2 months)"}
                            </button>
                            <button
                              type="button"
                              onClick={() => setIsYoungInfant(false)}
                              className={`flex-1 rounded-lg border px-3 py-2 text-xs font-semibold transition-colors duration-150 ${
                                !isYoungInfant
                                  ? "border-[#006B60] bg-[#006B60] text-white"
                                  : "border-[#E5E5E5] bg-white text-[#171717] hover:border-[#006B60]"
                              }`}
                            >
                              {isBn ? "না (২ মাস+)" : "No (2m+)"}
                            </button>
                          </div>
                        </div>
                      )}

                      <h2 className="text-xl font-semibold text-[#171717]">
                        {isBn
                          ? "কতদিন ধরে এই সমস্যা হচ্ছে?"
                          : "How long has this been happening?"}
                      </h2>
                      <div className="mt-4 space-y-3">
                        {(
                          [
                            { id: "today", bn: "আজই শুরু হয়েছে", en: "Started today (< 24 hours)" },
                            { id: "oneToTwoDays", bn: "১–২ দিন ধরে", en: "1–2 days" },
                            { id: "threePlusDays", bn: "৩ দিন বা তার বেশি", en: "3+ days" },
                          ] as const
                        ).map((opt) => (
                          <button
                            key={opt.id}
                            type="button"
                            onClick={() => {
                              setDuration(opt.id);
                              setFollowUpStep(1);
                            }}
                            className={`flex w-full items-center justify-between rounded-xl border p-4 text-left text-sm font-semibold transition-colors duration-150 ${
                              duration === opt.id
                                ? "border-[#006B60] bg-[#EEF6F5] text-[#006B60]"
                                : "border-[#E5E5E5] bg-white text-[#171717] hover:border-[#006B60]/50"
                            }`}
                          >
                            <span>{isBn ? opt.bn : opt.en}</span>
                            <span className="text-xs font-semibold text-[#006B60]">
                              {isBn ? "নির্বাচন" : "Select"}
                            </span>
                          </button>
                        ))}
                      </div>
                      <div className="mt-5 flex items-center justify-start border-t border-[#E5E5E5]/70 pt-4">
                        <button
                          type="button"
                          onClick={() => navigateTo("symptoms")}
                          className="inline-flex items-center gap-2 rounded-xl border border-[#E5E5E5] bg-white px-4 py-2 text-sm font-semibold text-[#171717] transition-colors duration-150 hover:border-[#006B60] hover:bg-[#EEF6F5] hover:text-[#006B60]"
                        >
                          <IconChevronLeft className="h-4 w-4" />
                          {isBn ? "লক্ষণ পরিবর্তন করুন" : "Back to symptoms"}
                        </button>
                      </div>
                    </div>
                  )}

                  {followUpStep === 1 && (
                    <div className="mt-5">
                      <h2 className="text-xl font-semibold text-[#171717]">
                        {isBn
                          ? "লক্ষণের তীব্রতা কেমন?"
                          : "How severe are the symptoms?"}
                      </h2>
                      <div className="mt-4 space-y-3">
                        {(
                          [
                            {
                              id: "mild",
                              bn: "মৃদু — স্বাভাবিক কাজকর্ম করা যাচ্ছে",
                              en: "Mild — able to drink, eat, and move normally",
                            },
                            {
                              id: "moderate",
                              bn: "মাঝারি — কষ্ট হচ্ছে বা দৈনন্দিন কাজে বাধা দিচ্ছে",
                              en: "Moderate — uncomfortable or interfering with daily activities",
                            },
                            {
                              id: "severe",
                              bn: "তীব্র — অসহ্য বা দ্রুত খারাপ হচ্ছে",
                              en: "Severe — intense pain, distress, or rapidly worsening",
                            },
                          ] as const
                        ).map((opt) => (
                          <button
                            key={opt.id}
                            type="button"
                            onClick={() => {
                              setSeverity(opt.id);
                              setFollowUpStep(2);
                            }}
                            className={`flex w-full items-center justify-between rounded-xl border p-4 text-left text-sm font-semibold transition-colors duration-150 ${
                              severity === opt.id
                                ? "border-[#006B60] bg-[#EEF6F5] text-[#006B60]"
                                : "border-[#E5E5E5] bg-white text-[#171717] hover:border-[#006B60]/50"
                            }`}
                          >
                            <span>{isBn ? opt.bn : opt.en}</span>
                            <span className="text-xs font-semibold text-[#006B60]">
                              {isBn ? "নির্বাচন" : "Select"}
                            </span>
                          </button>
                        ))}
                      </div>
                      <div className="mt-5 flex items-center justify-start border-t border-[#E5E5E5]/70 pt-4">
                        <button
                          type="button"
                          onClick={() => setFollowUpStep(0)}
                          className="inline-flex items-center gap-2 rounded-xl border border-[#E5E5E5] bg-white px-4 py-2 text-sm font-semibold text-[#171717] transition-colors duration-150 hover:border-[#006B60] hover:bg-[#EEF6F5] hover:text-[#006B60]"
                        >
                          <IconChevronLeft className="h-4 w-4" />
                          {isBn ? "আগের ধাপ" : "Previous step"}
                        </button>
                      </div>
                    </div>
                  )}

                  {followUpStep === 2 && (
                    <div className="mt-5">
                      <h2 className="text-xl font-semibold text-[#171717]">
                        {isBn
                          ? "এর কোনো জরুরি বিপদচিহ্ন কি আছে?"
                          : "Are any of these WHO danger signs present?"}
                      </h2>
                      <p className="mt-1 text-xs text-[#525252]">
                        {isBn
                          ? "থাকলে টিক দিন। নিশ্চিত না হলে নিচের 'আমি নিশ্চিত নই' অপশনটি বেছে নিন।"
                          : "Select any that apply. If unsure, choose 'I am not sure' so Outpost escalates safely."}
                      </p>

                      <div className="mt-4 space-y-2">
                        {applicableFlags.map((rule) => {
                          const checked = dangerSigns.includes(rule.id);
                          return (
                            <button
                              key={rule.id}
                              type="button"
                              onClick={() => toggleDangerSign(rule.id)}
                              className={`flex w-full items-start gap-3 rounded-xl border p-4 text-left text-xs font-medium transition-colors duration-150 ${
                                checked
                                  ? "border-[#B3261E] bg-[#FCE9E7] text-[#B3261E]"
                                  : "border-[#E5E5E5] bg-white text-[#171717] hover:border-[#B3261E]/40"
                              }`}
                            >
                              <span
                                className={`mt-0.5 flex h-4 w-4 shrink-0 items-center justify-center rounded border ${
                                  checked
                                    ? "border-[#B3261E] bg-[#B3261E] text-white"
                                    : "border-[#A3A3A3] bg-white"
                                }`}
                              >
                                {checked && <IconCheck className="h-3 w-3" />}
                              </span>
                              <span>{isBn ? rule.titleBn : rule.titleEn}</span>
                            </button>
                          );
                        })}

                        <button
                          type="button"
                          onClick={() => {
                            setDangerSigns([]);
                            setUnsureDangerSigns((prev) => !prev);
                          }}
                          className={`flex w-full items-center gap-3 rounded-xl border p-4 text-left text-xs font-semibold transition-colors duration-150 ${
                            unsureDangerSigns
                              ? "border-[#825500] bg-[#FFF0D2] text-[#825500]"
                              : "border-[#E5E5E5] bg-[#FAFAFA] text-[#525252] hover:border-[#825500]/40"
                          }`}
                        >
                          <span
                            className={`flex h-4 w-4 shrink-0 items-center justify-center rounded border ${
                              unsureDangerSigns
                                ? "border-[#825500] bg-[#825500] text-white"
                                : "border-[#A3A3A3] bg-white"
                            }`}
                          >
                            {unsureDangerSigns && <IconCheck className="h-3 w-3" />}
                          </span>
                          <span>
                            {isBn
                              ? "আমি নিশ্চিত নই (নিরাপত্তার জন্য চিকিৎসক পর্যালোচনা যুক্ত হবে)"
                              : "I am not sure (escalates safely and flags for clinician review)"}
                          </span>
                        </button>
                      </div>

                      <div className="mt-5 flex items-center justify-between gap-3 border-t border-[#E5E5E5]/70 pt-4">
                        <button
                          type="button"
                          onClick={() => setFollowUpStep(1)}
                          className="inline-flex items-center gap-2 rounded-xl border border-[#E5E5E5] bg-white px-4 py-2 text-sm font-semibold text-[#171717] transition-colors duration-150 hover:border-[#006B60] hover:bg-[#EEF6F5] hover:text-[#006B60]"
                        >
                          <IconChevronLeft className="h-4 w-4" />
                          {isBn ? "আগের ধাপ" : "Previous step"}
                        </button>
                        <button
                          type="button"
                          onClick={() =>
                            runTriageAndSave({
                              who: forWhom,
                              selectedSymptoms: symptoms,
                              dur: duration,
                              sev: severity,
                              flags: dangerSigns,
                              unsure: unsureDangerSigns,
                              youngInfant: isYoungInfant,
                            })
                          }
                          className="rounded-xl bg-[#006B60] px-5 py-2 text-sm font-semibold text-white transition-colors duration-150 hover:bg-[#00584f]"
                        >
                          {isBn ? "ট্রায়াজ ফলাফল দেখুন" : "Evaluate triage"}
                        </button>
                      </div>
                    </div>
                  )}
                </div>
              )}

              {/* 5. TRIAGE RESULT SCREEN */}
              {screen === "result" && result && (
                <div className="space-y-4">
                  <div className="flex items-center justify-between">
                    <button
                      type="button"
                      onClick={() => navigateTo("followup", 2)}
                      className="inline-flex items-center gap-2 rounded-lg border border-[#E5E5E5] bg-white px-3 py-2 text-xs font-semibold text-[#171717] transition-colors duration-150 hover:border-[#006B60] hover:bg-[#EEF6F5] hover:text-[#006B60]"
                    >
                      <IconChevronLeft className="h-3.5 w-3.5" />
                      {isBn ? "উত্তর পরিবর্তন করুন" : "Back to edit answers"}
                    </button>
                  </div>

                  {/* Urgency Banner */}
                  <div
                    className={`rounded-2xl border p-5 ${
                      result.level === "emergency"
                        ? "border-[#B3261E]/30 bg-[#FCE9E7]"
                        : result.level === "seeClinicianToday"
                          ? "border-[#825500]/30 bg-[#FFF0D2]"
                          : "border-[#226C39]/30 bg-[#E7F4E9]"
                    }`}
                  >
                    <div className="flex flex-wrap items-center justify-between gap-2">
                      <TriageBadge level={result.level} />
                      {result.ruleLocked && (
                        <span className="inline-flex items-center gap-2 rounded-md bg-[#B3261E] px-2 py-1 text-xs font-semibold text-white">
                          <IconLock className="h-3 w-3" />
                          {isBn ? "জরুরি নিয়ম লকড" : "Emergency rule locked"}
                        </span>
                      )}
                    </div>
                    <h2 className="mt-3 text-xl font-semibold text-[#171717]">
                      {result.level === "emergency"
                        ? isBn
                          ? "জরুরি — এখনই হাসপাতালে যান"
                          : "Emergency — Seek care immediately"
                        : result.level === "seeClinicianToday"
                          ? isBn
                            ? "আজই চিকিৎসক দেখান"
                            : "See a clinician today"
                          : isBn
                            ? "বাড়িতে নিরাপদ পরিচর্যা"
                            : "Safe home care and monitoring"}
                    </h2>
                    <p className="mt-2 text-sm leading-relaxed text-[#171717]">
                      {isBn ? result.reasonBn : result.reasonEn}
                    </p>
                  </div>

                  {/* Vertical Stepped Clinical Care Plan (broken up from 3-card row) */}
                  <div className="rounded-2xl border border-[#E5E5E5] bg-[#FAFAFA] p-4">
                    <p className="text-xs font-semibold text-[#525252]">
                      {isBn ? "পরবর্তী করণীয় ধাপ" : "Recommended care sequence"}
                    </p>
                    <ol className="mt-3 divide-y divide-[#E5E5E5]/70">
                      <li className="flex items-start gap-3 py-2 first:pt-0">
                        <span className="flex h-6 w-6 shrink-0 items-center justify-center rounded-full bg-[#006B60] text-xs font-semibold text-white">
                          1
                        </span>
                        <div className="text-xs">
                          <p className="font-semibold text-[#171717]">
                            {isBn ? "এখনই করণীয়" : "Immediate action"}
                          </p>
                          <p className="mt-0.5 text-[#525252]">
                            {result.level === "emergency"
                              ? isBn
                                ? "৯৯৯-এ কল করুন বা নিকটস্থ জরুরি বিভাগে রওনা দিন।"
                                : "Call 999 or head straight to the nearest emergency hospital."
                              : result.level === "seeClinicianToday"
                                ? isBn
                                  ? "আজকের মধ্যেই নিকটস্থ স্বাস্থ্য কমপ্লেক্স বা ক্লিনিকে যান।"
                                  : "Visit your nearest clinic or upazila health complex today."
                                : isBn
                                  ? "বিশ্রাম নিন এবং পর্যাপ্ত নিরাপদ তরল পান করুন।"
                                  : "Rest, stay hydrated with safe fluids, and monitor symptoms."}
                          </p>
                        </div>
                      </li>
                      <li className="flex items-start gap-3 py-2">
                        <span className="flex h-6 w-6 shrink-0 items-center justify-center rounded-full bg-[#EEF6F5] text-xs font-semibold text-[#006B60]">
                          2
                        </span>
                        <div className="text-xs">
                          <p className="font-semibold text-[#171717]">
                            {isBn ? "ক্লিনিশিয়ান সিঙ্ক" : "Clinician review sync"}
                          </p>
                          <p className="mt-0.5 text-[#525252]">
                            {isBn
                              ? "কেসটি ডিভাইসে সংরক্ষিত হয়েছে; অনলাইনে গেলে চিকিৎসকের রিভিউয়ের জন্য সিঙ্ক করুন।"
                              : "Saved on-device. Sync when online so a reviewing clinician can confirm or override urgency."}
                          </p>
                        </div>
                      </li>
                      <li className="flex items-start gap-3 py-2 last:pb-0">
                        <span className="flex h-6 w-6 shrink-0 items-center justify-center rounded-full bg-[#EEF6F5] text-xs font-semibold text-[#006B60]">
                          3
                        </span>
                        <div className="text-xs">
                          <p className="font-semibold text-[#171717]">
                            {isBn ? "পুনরায় যাচাই" : "Escalation watch"}
                          </p>
                          <p className="mt-0.5 text-[#525252]">
                            {isBn
                              ? "লক্ষণ বাড়লে বা নতুন বিপদচিহ্ন দেখা দিলে অবিলম্বে জরুরি সেবা নিন।"
                              : "If symptoms worsen or any new danger sign appears, escalate to emergency care immediately."}
                          </p>
                        </div>
                      </li>
                    </ol>
                  </div>

                  {/* WHO Citation */}
                  <div className="rounded-xl border border-[#E5E5E5] bg-[#EEF6F5] p-4">
                    <p className="text-xs font-semibold text-[#006B60]">
                      {isBn ? "WHO নির্দেশিকা সূত্র" : "WHO guideline citation"}
                    </p>
                    <p className="mt-1 text-xs font-medium text-[#171717]">
                      {result.guidelineSource} — {result.sectionCitation}
                    </p>
                  </div>

                  {/* Expandable Safety Audit */}
                  <div className="rounded-xl border border-[#E5E5E5] bg-white">
                    <button
                      type="button"
                      onClick={() => setAuditOpen((prev) => !prev)}
                      className="flex w-full items-center justify-between px-4 py-3 text-left text-xs font-semibold text-[#171717]"
                    >
                      <span className="inline-flex items-center gap-2">
                        <IconShield className="h-4 w-4 text-[#006B60]" />
                        {isBn
                          ? "সেফটি অডিট (Deterministic Rule Engine)"
                          : "Safety audit (Deterministic rule engine)"}
                      </span>
                      <IconChevronDown
                        className={`h-4 w-4 text-[#006B60] transition-transform ${
                          auditOpen ? "rotate-180" : ""
                        }`}
                      />
                    </button>
                    {auditOpen && (
                      <ul className="space-y-2 border-t border-[#E5E5E5] px-4 py-3 text-xs text-[#525252]">
                        <li className="font-medium text-[#171717]">
                          {result.ruleLocked
                            ? "Emergency rule locked — AI cannot downgrade this result."
                            : "Evaluated by deterministic WHO rules (0% under-triage across 60/60 vignettes)."}
                        </li>
                        <li>
                          No diagnoses generated; zero medication names or
                          dosages output.
                        </li>
                        <li>
                          Executed 100% client-side in under 1 ms (works in
                          offline mode).
                        </li>
                        <li>
                          Clinician review flag:{" "}
                          <span className="font-semibold text-[#171717]">
                            {result.needsClinicianReview ? "Flagged" : "Standard"}
                          </span>
                        </li>
                      </ul>
                    )}
                  </div>

                  {/* Sync Feedback */}
                  {syncMessage && (
                    <div className="flex flex-wrap items-center justify-between gap-2 rounded-xl border border-[#006B60]/25 bg-[#EEF6F5] px-4 py-2 text-xs font-semibold text-[#006B60]">
                      <span>{syncMessage}</span>
                      <Link href="/portal" className="underline">
                        Open clinician portal
                      </Link>
                    </div>
                  )}

                  {/* Primary Action Buttons */}
                  <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
                    {result.level === "emergency" && (
                      <button
                        type="button"
                        onClick={() => setCall999Open(true)}
                        className="inline-flex items-center justify-center gap-2 rounded-xl bg-[#B3261E] px-4 py-3 text-sm font-semibold text-white transition-colors duration-150 hover:bg-[#911e18]"
                      >
                        <IconPhone className="h-4 w-4" />
                        {isBn ? "জরুরি ৯৯৯ কল করুন" : "Call 999 emergency"}
                      </button>
                    )}

                    <button
                      type="button"
                      onClick={() => openSecondaryScreen("facilities")}
                      className="inline-flex items-center justify-center gap-2 rounded-xl bg-[#006B60] px-4 py-3 text-sm font-semibold text-white transition-colors duration-150 hover:bg-[#00584f]"
                    >
                      <IconHospital className="h-4 w-4" />
                      {isBn ? "নিকটস্থ হাসপাতাল দেখুন" : "Find nearest facility"}
                    </button>

                    <button
                      type="button"
                      onClick={handleSyncNow}
                      className="inline-flex items-center justify-center gap-2 rounded-xl border border-[#006B60] bg-white px-4 py-3 text-sm font-semibold text-[#006B60] transition-colors duration-150 hover:bg-[#EEF6F5]"
                    >
                      <IconSync className="h-4 w-4" />
                      {activeCaseSynced
                        ? isBn
                          ? "ক্লিনিশিয়ান পোর্টালে সিঙ্কড"
                          : "Synced to clinician portal"
                        : isBn
                          ? "ক্লিনিশিয়ান পোর্টালে সিঙ্ক করুন"
                          : "Sync to clinician portal"}
                    </button>

                    <button
                      type="button"
                      onClick={() => resetAssessment("who")}
                      className="rounded-xl border border-[#E5E5E5] bg-[#F4F4F5] px-4 py-3 text-sm font-semibold text-[#171717] transition-colors duration-150 hover:bg-[#EEF6F5]"
                    >
                      {isBn ? "নতুন যাচাই শুরু করুন" : "New assessment"}
                    </button>
                  </div>
                </div>
              )}

              {/* 6. NEARBY FACILITIES SCREEN */}
              {screen === "facilities" && (
                <div className="space-y-4">
                  <div className="flex items-center justify-between">
                    <button
                      type="button"
                      onClick={() => navigateTo(returnScreen)}
                      className="inline-flex items-center gap-2 rounded-lg border border-[#E5E5E5] bg-white px-3 py-2 text-xs font-semibold text-[#171717] transition-colors duration-150 hover:border-[#006B60] hover:bg-[#EEF6F5] hover:text-[#006B60]"
                    >
                      <IconChevronLeft className="h-3.5 w-3.5" />
                      {returnScreen === "splash"
                        ? isBn
                          ? "শুরুতে ফিরুন"
                          : "Back to start"
                        : isBn
                          ? "পেছনে যান"
                          : "Back"}
                    </button>
                  </div>

                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <div>
                      <h2 className="text-xl font-semibold text-[#171717]">
                        {isBn ? "নিকটস্থ স্বাস্থ্যকেন্দ্র" : "Nearest health facilities"}
                      </h2>
                      <p className="text-xs text-[#525252]">
                        {isBn ? origin.labelBn : origin.labelEn}
                        {offlineMode
                          ? isBn
                            ? " · অফলাইন ডাটাবেস"
                            : " · Offline bundled dataset"
                          : liveOsmFacilities.length > 0
                            ? isBn
                              ? ` · লাইভ OpenStreetMap (${liveOsmFacilities.length})`
                              : ` · Live OpenStreetMap (${liveOsmFacilities.length} nearby)`
                            : ""}
                      </p>
                    </div>

                    <button
                      type="button"
                      onClick={handleUseMyGps}
                      className="inline-flex items-center gap-2 rounded-xl border border-[#006B60] bg-[#EEF6F5] px-3 py-2 text-xs font-semibold text-[#006B60] hover:bg-[#d7ebe6]"
                    >
                      <IconPin className="h-3.5 w-3.5" />
                      {isBn ? "আমার GPS ব্যবহার করুন" : "Use my GPS"}
                    </button>
                  </div>

                  {gpsStatus && (
                    <div className="rounded-xl border border-[#825500]/25 bg-[#FFF0D2] px-3 py-2 text-xs text-[#825500]">
                      {gpsStatus}
                    </div>
                  )}

                  {/* Quick District Selector */}
                  <div>
                    <p className="mb-2 text-xs font-medium text-[#525252]">
                      {isBn
                        ? "অথবা বাংলাদেশের জেলা নির্বাচন করুন:"
                        : "Or select a Bangladesh district:"}
                    </p>
                    <div className="flex flex-wrap gap-2">
                      {TEST_LOCATIONS.map((loc) => (
                        <button
                          key={loc.id}
                          type="button"
                          onClick={() => {
                            setGpsStatus(null);
                            setOrigin({
                              lat: loc.lat,
                              lon: loc.lon,
                              labelBn: `${loc.labelBn} · ৫০ কিমি এর মধ্যে`,
                              labelEn: `${loc.labelEn} · Within 50 km radius`,
                              isGps: false,
                            });
                          }}
                          className="rounded-md border border-[#E5E5E5] bg-[#FAFAFA] px-3 py-1 text-xs font-medium text-[#171717] hover:border-[#006B60] hover:bg-[#EEF6F5]"
                        >
                          {isBn ? loc.labelBn : loc.labelEn}
                        </button>
                      ))}
                    </div>
                  </div>

                  {/* Type Filter Pills */}
                  <div className="flex flex-wrap gap-2">
                    {(
                      [
                        { id: "all", bn: "সবগুলো", en: "All" },
                        { id: "hospital", bn: "হাসপাতাল", en: "Hospitals" },
                        { id: "clinic", bn: "ক্লিনিক", en: "Clinics" },
                        { id: "pharmacy", bn: "ফার্মেসি", en: "Pharmacies" },
                      ] as const
                    ).map((tab) => (
                      <button
                        key={tab.id}
                        type="button"
                        onClick={() => setFacilityFilter(tab.id)}
                        className={`rounded-lg px-3 py-1 text-xs font-medium transition-colors duration-150 ${
                          facilityFilter === tab.id
                            ? "bg-[#006B60] text-white"
                            : "border border-[#E5E5E5] bg-white text-[#525252] hover:bg-[#EEF6F5]"
                        }`}
                      >
                        {isBn ? tab.bn : tab.en}
                      </button>
                    ))}
                  </div>

                  {loadingFacilities && (
                    <p className="text-xs text-[#525252]">
                      {isBn
                        ? "OpenStreetMap থেকে কাছাকাছি হাসপাতাল ও ফার্মেসি খোঁজা হচ্ছে..."
                        : "Fetching live nearby hospitals, clinics, and pharmacies from OpenStreetMap..."}
                    </p>
                  )}

                  <div className="max-h-[420px] space-y-3 overflow-y-auto pr-1">
                    {nearbyFacilities.slice(0, 15).map((f) => (
                      <div
                        key={f.id}
                        className="rounded-xl border border-[#E5E5E5] bg-[#FAFAFA] p-4"
                      >
                        <div className="flex flex-wrap items-start justify-between gap-2">
                          <div>
                            <div className="flex items-center gap-2">
                              <span className="rounded-md bg-[#EEF6F5] px-2 py-0.5 text-xs font-semibold capitalize text-[#006B60]">
                                {f.type}
                              </span>
                              <span className="font-mono text-xs font-medium tabular-nums text-[#006B60]">
                                {f.distanceKm.toFixed(1)} km · ~{f.travelTimeMin} min
                              </span>
                            </div>
                            <p className="mt-1 text-sm font-semibold text-[#171717]">
                              {isBn ? f.nameBn : f.nameEn}
                            </p>
                            {f.address && (
                              <p className="text-xs text-[#525252]">
                                {f.address}
                              </p>
                            )}
                          </div>

                          <div className="flex items-center gap-2">
                            {f.phone && (
                              <a
                                href={`tel:${f.phone}`}
                                className="inline-flex items-center gap-2 rounded-lg border border-[#E5E5E5] bg-white px-3 py-2 text-xs font-semibold text-[#171717] hover:bg-[#EEF6F5]"
                              >
                                <IconPhone className="h-3.5 w-3.5" />
                                {isBn ? "কল" : "Call"}
                              </a>
                            )}
                            <a
                              href={`https://www.google.com/maps/dir/?api=1&destination=${f.lat},${f.lon}`}
                              target="_blank"
                              rel="noopener noreferrer"
                              className="rounded-lg bg-[#006B60] px-3 py-2 text-xs font-semibold text-white hover:bg-[#00584f]"
                            >
                              {isBn ? "দিকনির্দেশনা" : "Directions"}
                            </a>
                          </div>
                        </div>
                      </div>
                    ))}
                  </div>
                </div>
              )}

              {/* 7. CASE HISTORY & SYNC SCREEN */}
              {screen === "history" && (
                <div className="space-y-4">
                  <div className="flex items-center justify-between">
                    <button
                      type="button"
                      onClick={() => navigateTo(returnScreen)}
                      className="inline-flex items-center gap-2 rounded-lg border border-[#E5E5E5] bg-white px-3 py-2 text-xs font-semibold text-[#171717] transition-colors duration-150 hover:border-[#006B60] hover:bg-[#EEF6F5] hover:text-[#006B60]"
                    >
                      <IconChevronLeft className="h-3.5 w-3.5" />
                      {returnScreen === "splash"
                        ? isBn
                          ? "শুরুতে ফিরুন"
                          : "Back to start"
                        : isBn
                          ? "পেছনে যান"
                          : "Back"}
                    </button>
                  </div>

                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <div>
                      <h2 className="text-xl font-semibold text-[#171717]">
                        {isBn ? "কেস ইতিহাস ও সিঙ্ক" : "Case history and sync"}
                      </h2>
                      <p className="text-xs text-[#525252]">
                        {pendingCount > 0
                          ? isBn
                            ? `${pendingCount}টি কেস সিঙ্কের অপেক্ষায় আছে`
                            : `${pendingCount} pending case${pendingCount > 1 ? "s" : ""} waiting to sync`
                          : isBn
                            ? "সব কেস ক্লিনিশিয়ান পোর্টালে সিঙ্ক করা আছে"
                            : "All cases synced with Clinician Portal"}
                      </p>
                    </div>
                    <button
                      type="button"
                      onClick={handleSyncNow}
                      className="inline-flex items-center gap-2 rounded-xl bg-[#006B60] px-4 py-2 text-xs font-semibold text-white hover:bg-[#00584f]"
                    >
                      <IconSync className="h-3.5 w-3.5" />
                      {isBn ? "এখনই সিঙ্ক করুন" : "Sync now"}
                    </button>
                  </div>

                  {syncMessage && (
                    <div className="flex flex-wrap items-center justify-between gap-2 rounded-xl border border-[#006B60]/25 bg-[#EEF6F5] px-3 py-2 text-xs font-semibold text-[#006B60]">
                      <span>{syncMessage}</span>
                      <Link href="/portal" className="underline">
                        Open clinician portal
                      </Link>
                    </div>
                  )}

                  <div className="space-y-3">
                    {historyCases.map((item) => (
                      <div
                        key={item.id}
                        className="rounded-xl border border-[#E5E5E5] bg-[#FAFAFA] p-4"
                      >
                        <div className="flex flex-wrap items-center justify-between gap-2">
                          <div className="flex flex-wrap items-center gap-2">
                            <TriageBadge level={item.level} />
                            <span
                              className={`rounded-md px-2 py-1 text-xs font-medium ${
                                item.sync_status === "synced"
                                  ? "bg-[#E7F4E9] text-[#226C39]"
                                  : "bg-[#FFF0D2] text-[#825500]"
                              }`}
                            >
                              {item.sync_status === "synced"
                                ? isBn
                                  ? "সিঙ্কড"
                                  : "Synced"
                                : isBn
                                  ? "পেন্ডিং সিঙ্ক"
                                  : "Pending sync"}
                            </span>
                          </div>
                          <span className="font-mono text-xs tabular-nums text-[#737373]">
                            {new Date(item.created_at).toLocaleString()}
                          </span>
                        </div>

                        <p className="mt-2 text-xs leading-relaxed text-[#171717]">
                          {item.reason}
                        </p>

                        {item.clinician_decision && (
                          <div className="mt-3 rounded-lg border border-[#226C39]/25 bg-[#E7F4E9] p-3 text-xs text-[#171717]">
                            <p className="font-semibold capitalize text-[#226C39]">
                              Clinician decision: {item.clinician_decision}
                            </p>
                            {item.clinician_note && (
                              <p className="mt-1 text-[#171717]">
                                Note: {item.clinician_note}
                              </p>
                            )}
                          </div>
                        )}

                        {item.sync_status === "synced" && (
                          <div className="mt-3 flex justify-end">
                            <Link
                              href={`/case?id=${encodeURIComponent(item.id)}`}
                              className="text-xs font-semibold text-[#006B60] hover:underline"
                            >
                              Review in clinician portal
                            </Link>
                          </div>
                        )}
                      </div>
                    ))}
                  </div>
                </div>
              )}
            </div>
          </div>
        </div>

        {/* Right Sidebar: Clinical Test Presets & Round-Trip Guide */}
        <aside className="space-y-4 lg:col-span-4">
          <div className="rounded-2xl border border-[#E5E5E5] bg-white p-5">
            <h3 className="text-sm font-semibold text-[#171717]">
              Sample WHO clinical cases
            </h3>
            <p className="mt-1 text-xs text-[#525252]">
              Run a pre-filled WHO vignette immediately or complete the intake
              manually on the left.
            </p>

            <div className="mt-4 space-y-3">
              <button
                type="button"
                onClick={() => runPresetDemo("emergency")}
                className="w-full rounded-xl border border-[#B3261E]/25 bg-[#FCE9E7]/70 p-3 text-left transition-colors duration-150 hover:bg-[#FCE9E7]"
              >
                <p className="text-xs font-semibold text-[#B3261E]">
                  Emergency · IMCI child danger sign
                </p>
                <p className="mt-0.5 text-xs text-[#525252]">
                  Fever + unable to drink or breastfeed · Rule locked
                </p>
              </button>

              <button
                type="button"
                onClick={() => runPresetDemo("maternal")}
                className="w-full rounded-xl border border-[#825500]/25 bg-[#FFF0D2]/70 p-3 text-left transition-colors duration-150 hover:bg-[#FFF0D2]"
              >
                <p className="text-xs font-semibold text-[#825500]">
                  Maternal · Uncertainty escalation
                </p>
                <p className="mt-0.5 text-xs text-[#525252]">
                  Pregnant + headache + unsure danger signs · Flagged
                </p>
              </button>

              <button
                type="button"
                onClick={() => runPresetDemo("homecare")}
                className="w-full rounded-xl border border-[#226C39]/25 bg-[#E7F4E9]/70 p-3 text-left transition-colors duration-150 hover:bg-[#E7F4E9]"
              >
                <p className="text-xs font-semibold text-[#226C39]">
                  Home care · Mild adult fever
                </p>
                <p className="mt-0.5 text-xs text-[#525252]">
                  Mild fever and cough started today, zero red flags
                </p>
              </button>
            </div>
          </div>

          <div className="rounded-2xl border border-[#E5E5E5] bg-white p-5">
            <h3 className="text-sm font-semibold text-[#171717]">
              Verify offline-to-clinician sync
            </h3>
            <ol className="mt-3 space-y-2 text-xs text-[#525252]">
              <li>
                <span className="font-semibold text-[#006B60]">1.</span> Toggle{" "}
                <strong className="text-[#171717]">Offline mode</strong> on and
                evaluate any case.
              </li>
              <li>
                <span className="font-semibold text-[#006B60]">2.</span> Switch
                back online and select{" "}
                <strong className="text-[#171717]">
                  Sync to clinician portal
                </strong>
                .
              </li>
              <li>
                <span className="font-semibold text-[#006B60]">3.</span> Open{" "}
                <Link
                  href="/portal"
                  className="font-semibold text-[#006B60] underline"
                >
                  Clinician Portal
                </Link>
                , confirm or override with a note, then inspect{" "}
                <strong className="text-[#171717]">History</strong> here.
              </li>
            </ol>

            <div className="mt-4 flex flex-col gap-2">
              <Link
                href="/portal"
                className="rounded-xl bg-[#006B60] px-4 py-2 text-center text-xs font-semibold text-white hover:bg-[#00584f]"
              >
                Open clinician portal
              </Link>
              <Link
                href="/eval"
                className="rounded-xl border border-[#E5E5E5] bg-[#F4F4F5] px-4 py-2 text-center text-xs font-semibold text-[#171717] hover:bg-[#EEF6F5]"
              >
                View 60/60 safety evaluation
              </Link>
            </div>
          </div>
        </aside>
      </div>

      {/* 999 Emergency Call Modal */}
      {call999Open && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="w-full max-w-sm rounded-2xl border border-[#B3261E]/30 bg-white p-6 shadow-xl">
            <p className="text-xs font-semibold text-[#B3261E]">
              Bangladesh National Emergency Service
            </p>
            <h3 className="mt-1 text-xl font-semibold text-[#171717]">
              {isBn ? "জরুরি অ্যাম্বুলেন্স: ৯৯৯" : "Emergency call: 999"}
            </h3>
            <p className="mt-2 text-xs leading-relaxed text-[#525252]">
              {isBn
                ? "মোবাইল ডিভাইস থেকে নিচের বাটনে ট্যাপ করলে সরাসরি ৯৯৯ ডায়ালার খুলবে।"
                : "On a mobile device, tapping Dial 999 launches your phone dialer immediately."}
            </p>
            <div className="mt-5 flex gap-3">
              <a
                href="tel:999"
                className="inline-flex flex-1 items-center justify-center gap-2 rounded-xl bg-[#B3261E] px-4 py-2 text-sm font-semibold text-white hover:bg-[#911e18]"
              >
                <IconPhone className="h-4 w-4" />
                Dial 999
              </a>
              <button
                type="button"
                onClick={() => setCall999Open(false)}
                className="rounded-xl border border-[#E5E5E5] px-4 py-2 text-sm font-semibold text-[#171717] hover:bg-[#F4F4F5]"
              >
                Close
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
