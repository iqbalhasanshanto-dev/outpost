"use client";

import React, { useCallback, useEffect, useMemo, useRef, useState } from "react";
import Link from "next/link";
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
 * Full interactive Outpost Patient Triage Web App.
 * Runs 100% client-side so hackathon judges can test offline triage, bilingual UI,
 * voice input, nearby facilities, and round-trip Clinician Portal sync in any browser.
 */
export function PatientTriageApp() {
  const [lang, setLang] = useState<AppLanguage>("en");
  const [offlineMode, setOfflineMode] = useState(false);
  const [screen, setScreen] = useState<AppScreen>("splash");

  // Triage intake state
  const [forWhom, setForWhom] = useState<ForWhom>("myself");
  const [symptoms, setSymptoms] = useState<string[]>([]);
  const [followUpStep, setFollowUpStep] = useState<0 | 1 | 2>(0);
  const [duration, setDuration] = useState<SymptomDuration>("today");
  const [severity, setSeverity] = useState<SymptomSeverity>("mild");
  const [dangerSigns, setDangerSigns] = useState<string[]>([]);
  const [unsureDangerSigns, setUnsureDangerSigns] = useState(false);
  const [result, setResult] = useState<WebTriageResult | null>(null);
  const [activeCaseId, setActiveCaseId] = useState<string | null>(null);
  const [auditOpen, setAuditOpen] = useState(false);
  const [call999Open, setCall999Open] = useState(false);

  // Voice intake state
  const [voiceLang, setVoiceLang] = useState<AppLanguage>("en");
  const [isListening, setIsListening] = useState(false);
  const [voiceTranscript, setVoiceTranscript] = useState("");
  const [voiceNotice, setVoiceNotice] = useState<string | null>(null);
  const recognitionRef = useRef<SpeechRecognitionLike | null>(null);

  // Facilities state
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
  const [liveOsmFacilities, setLiveOsmFacilities] = useState<FacilityRecord[]>(
    []
  );
  const [loadingFacilities, setLoadingFacilities] = useState(false);
  const [gpsStatus, setGpsStatus] = useState<string | null>(null);

  // Case History & Sync state
  const [historyCases, setHistoryCases] = useState<CaseItem[]>([]);
  const [syncMessage, setSyncMessage] = useState<string | null>(null);

  const isBn = lang === "bn";

  const refreshHistory = useCallback(() => {
    setHistoryCases(getDemoPatientCases());
  }, []);

  useEffect(() => {
    refreshHistory();
  }, [refreshHistory]);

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
    setResult(null);
    setActiveCaseId(null);
    setAuditOpen(false);
    setVoiceTranscript("");
    setVoiceNotice(null);
    setSyncMessage(null);
    setScreen(nextScreen);
  }

  function runTriageAndSave(params: {
    who: ForWhom;
    selectedSymptoms: string[];
    dur: SymptomDuration;
    sev: SymptomSeverity;
    flags: string[];
    unsure: boolean;
  }) {
    const evaluated = evaluateWebTriage({
      forWhom: params.who,
      symptoms: params.selectedSymptoms,
      duration: params.dur,
      severity: params.sev,
      dangerSigns: params.flags,
      unsureDangerSigns: params.unsure,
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
      }),
      red_flags_json: JSON.stringify(evaluated.triggeredRedFlags),
      original_level: evaluated.level,
      level: evaluated.level,
      reason: evaluated.reasonEn,
      citation: `${evaluated.guidelineSource} — ${evaluated.sectionCitation}`,
      needs_review: evaluated.needsClinicianReview,
      sync_status: offlineMode ? "pending" : "pending",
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
    setScreen("result");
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
          : "Web Speech API is unavailable in this browser — tap any symptom card below."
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
            : `Detected: "${spoken}" — matched symptom cards selected.`
        );
      } else {
        setVoiceNotice(
          isBn
            ? `শোনা গেছে: "${spoken}" — নিচ থেকে সঠিক লক্ষণ কার্ডটি ট্যাপ করুন।`
            : `Heard: "${spoken}" — please tap the matching symptom card below.`
        );
      }
    };

    recognition.onerror = () => {
      setVoiceNotice(
        isBn
          ? "মাইক্রোফোন অনুমতি বা নেটওয়ার্ক পাওয়া যায়নি — নিচের লক্ষণ কার্ডগুলো ব্যবহার করুন।"
          : "Microphone permission or speech service unavailable — tap any symptom card below."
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
          : "Offline Mode is ON. Switch to Online Mode above to sync pending cases to the Clinician Portal."
      );
      return;
    }
    const uploaded = syncDemoPendingCases();
    refreshHistory();
    setSyncMessage(
      uploaded > 0
        ? isBn
          ? `${uploaded}টি কেস ক্লিনিশিয়ান পোর্টালে সিঙ্ক হয়েছে!`
          : `Synced ${uploaded} case${uploaded > 1 ? "s" : ""} to the Clinician Portal!`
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
            : "Location permission denied. Pick any Bangladesh district below to preview local routing."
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
      {/* Judge Guide / Live Mode Strip */}
      <div className="mb-6 rounded-2xl border border-[#D6E5E1] bg-white p-4 shadow-xs">
        <div className="flex flex-col gap-3 md:flex-row md:items-center md:justify-between">
          <div>
            <div className="flex flex-wrap items-center gap-2">
              <span className="rounded-full bg-[#EAF5F2] px-2.5 py-0.5 text-[11px] font-bold text-[#006B60]">
                100% Client-Side WHO Triage Engine
              </span>
              <span className="rounded-full bg-[#FFF0D2] px-2.5 py-0.5 text-[11px] font-bold text-[#825500]">
                Prototype • Vignette-Tested (45/45)
              </span>
            </div>
            <p className="mt-1.5 text-sm text-[#173C38]">
              {isBn
                ? "সম্পূর্ণ অফলাইনে বাংলা ও ইংরেজিতে ট্রায়াজ যাচাই করুন, তারপর ক্লিনিশিয়ান পোর্টালে সিঙ্ক করে রিভিউ দেখুন।"
                : "Test Outpost completely offline (toggle Airplane Mode below), sync a case, then open Clinician Portal to confirm or override it."}
            </p>
          </div>

          <div className="flex flex-wrap items-center gap-2">
            {/* Simulated Offline Mode Toggle */}
            <button
              type="button"
              onClick={() => setOfflineMode((prev) => !prev)}
              className={`inline-flex items-center gap-2 rounded-xl border px-3 py-2 text-xs font-semibold transition ${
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
                  : "Simulated Offline Mode: ON"
                : isBn
                  ? "অনলাইন • সিঙ্কের জন্য প্রস্তুত"
                  : "Online • Ready to Sync"}
            </button>

            {/* Language Toggle */}
            <button
              type="button"
              onClick={() => {
                const next = lang === "bn" ? "en" : "bn";
                setLang(next);
                setVoiceLang(next);
              }}
              className="rounded-xl border border-[#D6E5E1] bg-[#F2F8F6] px-3 py-2 text-xs font-bold text-[#006B60] transition hover:bg-[#EAF5F2]"
            >
              {isBn ? "English" : "বাংলা"}
            </button>
          </div>
        </div>
      </div>

      {/* Main Split Layout: Mobile App Frame + Quick Judge Shortcuts */}
      <div className="grid grid-cols-1 gap-6 lg:grid-cols-12">
        {/* Interactive Patient Mobile App Shell */}
        <div className="lg:col-span-8">
          <div className="overflow-hidden rounded-3xl border border-[#D6E5E1] bg-white shadow-sm">
            {/* App Top Bar */}
            <div className="flex items-center justify-between border-b border-[#D6E5E1] bg-[#F8FBFA] px-5 py-3.5">
              <div className="flex items-center gap-2">
                <button
                  type="button"
                  onClick={() => setScreen("splash")}
                  className="text-base font-bold tracking-tight text-[#006B60]"
                >
                  outpost
                </button>
                <span
                  className={`rounded-full px-2 py-0.5 text-[11px] font-semibold ${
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

              <div className="flex items-center gap-1.5">
                <button
                  type="button"
                  onClick={() => setScreen(result ? "result" : "who")}
                  className={`rounded-lg px-2.5 py-1 text-xs font-semibold transition ${
                    screen === "who" ||
                    screen === "symptoms" ||
                    screen === "followup" ||
                    screen === "result"
                      ? "bg-[#006B60] text-white"
                      : "text-[#536C68] hover:bg-[#EAF5F2]"
                  }`}
                >
                  {isBn ? "ট্রায়াজ" : "Triage"}
                </button>
                <button
                  type="button"
                  onClick={() => setScreen("facilities")}
                  className={`rounded-lg px-2.5 py-1 text-xs font-semibold transition ${
                    screen === "facilities"
                      ? "bg-[#006B60] text-white"
                      : "text-[#536C68] hover:bg-[#EAF5F2]"
                  }`}
                >
                  {isBn ? "হাসপাতাল" : "Facilities"}
                </button>
                <button
                  type="button"
                  onClick={() => {
                    refreshHistory();
                    setScreen("history");
                  }}
                  className={`rounded-lg px-2.5 py-1 text-xs font-semibold transition ${
                    screen === "history"
                      ? "bg-[#006B60] text-white"
                      : "text-[#536C68] hover:bg-[#EAF5F2]"
                  }`}
                >
                  {isBn ? `ইতিহাস (${historyCases.length})` : `History (${historyCases.length})`}
                </button>
              </div>
            </div>

            {/* Screen Body */}
            <div className="p-5 sm:p-7">
              {/* 1. SPLASH SCREEN */}
              {screen === "splash" && (
                <div className="mx-auto max-w-lg py-4 text-center">
                  <img
                    src="/outpost-logo.png"
                    alt="Outpost"
                    className="mx-auto h-20 w-20 rounded-2xl border border-[#D6E5E1] object-cover shadow-xs"
                  />
                  <h1 className="mt-4 text-3xl font-bold tracking-tight text-[#006B60]">
                    {isBn ? "আউটপোস্ট (Outpost)" : "Outpost"}
                  </h1>
                  <p className="mt-2 text-sm leading-relaxed text-[#536C68]">
                    {isBn
                      ? "ইন্টারনেট ছাড়াই WHO নির্দেশিকা অনুযায়ী নিরাপদ প্রাথমিক স্বাস্থ্য ট্রায়াজ এবং নিকটস্থ স্বাস্থ্যকেন্দ্রের দিকনির্দেশনা।"
                      : "Offline-first WHO-aligned clinical triage and nearest facility routing — works even with zero connectivity."}
                  </p>

                  <div className="mt-6 flex flex-col gap-3 sm:flex-row sm:justify-center">
                    <button
                      type="button"
                      onClick={() => resetAssessment("who")}
                      className="rounded-xl bg-[#006B60] px-6 py-3.5 text-sm font-bold text-white shadow-xs transition hover:bg-[#00584f]"
                    >
                      {isBn ? "স্বাস্থ্য যাচাই শুরু করুন →" : "Start Triage Assessment →"}
                    </button>
                    <button
                      type="button"
                      onClick={() => setScreen("facilities")}
                      className="rounded-xl border border-[#006B60] bg-white px-5 py-3.5 text-sm font-semibold text-[#006B60] transition hover:bg-[#EAF5F2]"
                    >
                      {isBn ? "নিকটস্থ হাসপাতাল দেখুন" : "Find Nearest Facility"}
                    </button>
                  </div>

                  <div className="mt-6 rounded-2xl border border-[#D6E5E1] bg-[#F2F8F6] p-4 text-left text-xs text-[#536C68]">
                    <p className="font-semibold text-[#006B60]">
                      {isBn
                        ? "আপনার তথ্য আপনার ডিভাইসেই সুরক্ষিত"
                        : "Privacy & Safety Guarantee"}
                    </p>
                    <p className="mt-1">
                      {isBn
                        ? "আউটপোস্ট কখনোই রোগ নির্ণয় বা ওষুধের নাম/মাত্রা বলে না। এটি শুধুমাত্র জরুরি অবস্থা চিহ্নিত করে সঠিক স্বাস্থ্যকেন্দ্রে যেতে সাহায্য করে।"
                        : "Outpost never diagnoses conditions and never prescribes or names medications. Emergency danger signs are locked by a deterministic 9-rule WHO engine."}
                    </p>
                  </div>
                </div>
              )}

              {/* 2. WHO NEEDS CARE */}
              {screen === "who" && (
                <div>
                  <h2 className="text-xl font-bold text-[#173C38]">
                    {isBn ? "কার জন্য সাহায্য চান?" : "Who needs care?"}
                  </h2>
                  <p className="mt-1 text-sm text-[#536C68]">
                    {isBn
                      ? "সঠিক WHO নিয়ম চালু করতে একটি বেছে নিন"
                      : "Select a patient profile to activate age- and pregnancy-specific WHO rules"}
                  </p>

                  <div className="mt-5 space-y-3">
                    {(
                      [
                        {
                          id: "myself",
                          icon: "🧑",
                          titleBn: "আমি (প্রাপ্তবয়স্ক)",
                          titleEn: "Myself (Adult)",
                          subBn: "সাধারণ ও জরুরি প্রাপ্তবয়স্ক ট্রায়াজ",
                          subEn: "WHO PEN & ETAT adult danger-sign screening",
                        },
                        {
                          id: "child",
                          icon: "👶",
                          titleBn: "আমার শিশু (৫ বছরের নিচে)",
                          titleEn: "My child (Infant or under 5)",
                          subBn: "WHO IMCI শিশু বিপদচিহ্ন যাচাই",
                          subEn: "Activates WHO IMCI pediatric danger signs",
                        },
                        {
                          id: "pregnant",
                          icon: "🤰",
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
                          setScreen("symptoms");
                        }}
                        className={`flex w-full items-center justify-between rounded-2xl border p-4 text-left transition ${
                          forWhom === opt.id
                            ? "border-[#006B60] bg-[#EAF5F2]"
                            : "border-[#D6E5E1] bg-white hover:border-[#006B60]/50 hover:bg-[#F8FBFA]"
                        }`}
                      >
                        <div className="flex items-center gap-3.5">
                          <span className="flex h-11 w-11 items-center justify-center rounded-xl bg-white text-xl shadow-2xs">
                            {opt.icon}
                          </span>
                          <div>
                            <p className="text-base font-bold text-[#173C38]">
                              {isBn ? opt.titleBn : opt.titleEn}
                            </p>
                            <p className="text-xs text-[#536C68]">
                              {isBn ? opt.subBn : opt.subEn}
                            </p>
                          </div>
                        </div>
                        <span className="text-lg font-bold text-[#006B60]">
                          →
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
                      onClick={() => setScreen("who")}
                      className="text-xs font-semibold text-[#006B60] hover:underline"
                    >
                      ← {isBn ? "পেছনে" : "Back"}
                    </button>
                    <span className="rounded-full bg-[#EAF5F2] px-2.5 py-0.5 text-xs font-semibold text-[#006B60]">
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

                  <h2 className="mt-3 text-xl font-bold text-[#173C38]">
                    {isBn ? "কী ধরনের লক্ষণ দেখা যাচ্ছে?" : "What symptoms are present?"}
                  </h2>
                  <p className="mt-1 text-sm text-[#536C68]">
                    {isBn
                      ? "মুখে বলুন অথবা নিচ থেকে এক বা একাধিক লক্ষণ বেছে নিন"
                      : "Speak symptoms or tap one or more cards below"}
                  </p>

                  {/* Voice Bar with Independent BN/EN Toggle */}
                  <div className="mt-4 flex flex-wrap items-center gap-2">
                    <button
                      type="button"
                      onClick={handleVoiceToggle}
                      className={`flex flex-1 items-center justify-center gap-2 rounded-xl border px-4 py-2.5 text-xs font-bold transition ${
                        isListening
                          ? "border-[#B3261E] bg-[#FCE9E7] text-[#B3261E]"
                          : "border-[#006B60]/30 bg-[#EAF5F2] text-[#006B60] hover:bg-[#d8ede8]"
                      }`}
                    >
                      <span>{isListening ? "⏹" : "🎤"}</span>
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
                      className="rounded-xl border border-[#D6E5E1] bg-white px-3 py-2.5 text-xs font-bold text-[#006B60] hover:bg-[#F2F8F6]"
                      title="Voice recognition language"
                    >
                      {voiceLang === "bn" ? "বাংলা" : "EN"}
                    </button>
                  </div>

                  {(voiceNotice || voiceTranscript) && (
                    <div className="mt-2.5 rounded-xl border border-[#825500]/20 bg-[#FFF8EB] px-3.5 py-2 text-xs text-[#825500]">
                      {voiceNotice || voiceTranscript}
                    </div>
                  )}

                  {/* 12 Symptom Cards */}
                  <div className="mt-4 grid grid-cols-2 gap-2.5 sm:grid-cols-3">
                    {SYMPTOM_OPTIONS.map((opt) => {
                      const selected = symptoms.includes(opt.id);
                      return (
                        <button
                          key={opt.id}
                          type="button"
                          onClick={() => toggleSymptom(opt.id)}
                          className={`flex items-center gap-2.5 rounded-xl border p-3 text-left text-xs font-semibold transition ${
                            selected
                              ? "border-[#006B60] bg-[#EAF5F2] text-[#006B60] shadow-2xs"
                              : "border-[#D6E5E1] bg-white text-[#173C38] hover:border-[#006B60]/40"
                          }`}
                        >
                          <span className="text-base">{opt.emoji}</span>
                          <span className="leading-snug">
                            {isBn ? opt.labelBn : opt.labelEn}
                          </span>
                        </button>
                      );
                    })}
                  </div>

                  <div className="mt-5 flex justify-end">
                    <button
                      type="button"
                      disabled={symptoms.length === 0}
                      onClick={() => {
                        setFollowUpStep(0);
                        setScreen("followup");
                      }}
                      className="rounded-xl bg-[#006B60] px-6 py-3 text-sm font-bold text-white transition hover:bg-[#00584f] disabled:cursor-not-allowed disabled:opacity-50"
                    >
                      {isBn ? "পরবর্তী ধাপ →" : "Continue to Follow-Up →"}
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
                          setScreen("symptoms");
                        }
                      }}
                      className="text-xs font-semibold text-[#006B60] hover:underline"
                    >
                      ← {isBn ? "পেছনে" : "Back"}
                    </button>
                    <span className="text-xs font-bold text-[#536C68]">
                      {isBn
                        ? `ধাপ ${followUpStep + 1} / ৩`
                        : `Step ${followUpStep + 1} of 3`}
                    </span>
                  </div>

                  {/* Progress bar */}
                  <div className="mt-2 h-1.5 w-full overflow-hidden rounded-full bg-[#EAF5F2]">
                    <div
                      className="h-full rounded-full bg-[#006B60] transition-all"
                      style={{ width: `${((followUpStep + 1) / 3) * 100}%` }}
                    />
                  </div>

                  {followUpStep === 0 && (
                    <div className="mt-5">
                      <h2 className="text-xl font-bold text-[#173C38]">
                        {isBn ? "কতদিন ধরে এই সমস্যা হচ্ছে?" : "How long has this been happening?"}
                      </h2>
                      <div className="mt-4 space-y-2.5">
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
                            className={`flex w-full items-center justify-between rounded-xl border p-4 text-left text-sm font-semibold transition ${
                              duration === opt.id
                                ? "border-[#006B60] bg-[#EAF5F2] text-[#006B60]"
                                : "border-[#D6E5E1] bg-white text-[#173C38] hover:border-[#006B60]/50"
                            }`}
                          >
                            <span>{isBn ? opt.bn : opt.en}</span>
                            <span>→</span>
                          </button>
                        ))}
                      </div>
                    </div>
                  )}

                  {followUpStep === 1 && (
                    <div className="mt-5">
                      <h2 className="text-xl font-bold text-[#173C38]">
                        {isBn ? "লক্ষণের তীব্রতা কেমন?" : "How severe are the symptoms?"}
                      </h2>
                      <div className="mt-4 space-y-2.5">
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
                            className={`flex w-full items-center justify-between rounded-xl border p-4 text-left text-sm font-semibold transition ${
                              severity === opt.id
                                ? "border-[#006B60] bg-[#EAF5F2] text-[#006B60]"
                                : "border-[#D6E5E1] bg-white text-[#173C38] hover:border-[#006B60]/50"
                            }`}
                          >
                            <span>{isBn ? opt.bn : opt.en}</span>
                            <span>→</span>
                          </button>
                        ))}
                      </div>
                    </div>
                  )}

                  {followUpStep === 2 && (
                    <div className="mt-5">
                      <h2 className="text-xl font-bold text-[#173C38]">
                        {isBn
                          ? "এর কোনো জরুরি বিপদচিহ্ন কি আছে?"
                          : "Are any of these WHO danger signs present?"}
                      </h2>
                      <p className="mt-1 text-xs text-[#536C68]">
                        {isBn
                          ? "থাকলে টিক দিন। নিশ্চিত না হলে নিচের 'আমি নিশ্চিত নই' অপশনটি বেছে নিন।"
                          : "Select any that apply. If you are unsure, tap 'I am not sure' so Outpost escalates safely."}
                      </p>

                      <div className="mt-4 space-y-2">
                        {applicableFlags.map((rule) => {
                          const checked = dangerSigns.includes(rule.id);
                          return (
                            <button
                              key={rule.id}
                              type="button"
                              onClick={() => toggleDangerSign(rule.id)}
                              className={`flex w-full items-start gap-3 rounded-xl border p-3.5 text-left text-xs font-medium transition ${
                                checked
                                  ? "border-[#B3261E] bg-[#FCE9E7] text-[#B3261E]"
                                  : "border-[#D6E5E1] bg-white text-[#173C38] hover:border-[#B3261E]/40"
                              }`}
                            >
                              <span
                                className={`mt-0.5 flex h-4 w-4 shrink-0 items-center justify-center rounded border text-[10px] font-bold ${
                                  checked
                                    ? "border-[#B3261E] bg-[#B3261E] text-white"
                                    : "border-[#94ACA7] bg-white"
                                }`}
                              >
                                {checked ? "✓" : ""}
                              </span>
                              <span>{isBn ? rule.titleBn : rule.titleEn}</span>
                            </button>
                          );
                        })}

                        {/* Unsure option */}
                        <button
                          type="button"
                          onClick={() => {
                            setDangerSigns([]);
                            setUnsureDangerSigns((prev) => !prev);
                          }}
                          className={`flex w-full items-center gap-3 rounded-xl border p-3.5 text-left text-xs font-semibold transition ${
                            unsureDangerSigns
                              ? "border-[#825500] bg-[#FFF0D2] text-[#825500]"
                              : "border-[#D6E5E1] bg-[#F8FBFA] text-[#536C68] hover:border-[#825500]/40"
                          }`}
                        >
                          <span
                            className={`flex h-4 w-4 shrink-0 items-center justify-center rounded border text-[10px] font-bold ${
                              unsureDangerSigns
                                ? "border-[#825500] bg-[#825500] text-white"
                                : "border-[#94ACA7] bg-white"
                            }`}
                          >
                            {unsureDangerSigns ? "✓" : ""}
                          </span>
                          <span>
                            {isBn
                              ? "আমি নিশ্চিত নই (নিরাপত্তার জন্য চিকিৎসক পর্যালোচনা যুক্ত হবে)"
                              : "I am not sure (safely escalates & flags for clinician review)"}
                          </span>
                        </button>
                      </div>

                      <div className="mt-5 flex justify-end">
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
                            })
                          }
                          className="rounded-xl bg-[#006B60] px-6 py-3 text-sm font-bold text-white transition hover:bg-[#00584f]"
                        >
                          {isBn ? "ট্রায়াজ ফলাফল দেখুন →" : "Evaluate Triage Now →"}
                        </button>
                      </div>
                    </div>
                  )}
                </div>
              )}

              {/* 5. TRIAGE RESULT SCREEN */}
              {screen === "result" && result && (
                <div className="space-y-4">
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
                        <span className="rounded-full bg-[#B3261E] px-2.5 py-0.5 text-[11px] font-bold text-white">
                          🔒 {isBn ? "জরুরি নিয়ম লকড" : "Emergency Rule Locked"}
                        </span>
                      )}
                    </div>
                    <h2 className="mt-3 text-xl font-bold text-[#173C38]">
                      {result.level === "emergency"
                        ? isBn
                          ? "জরুরি — এখনই হাসপাতালে যান"
                          : "Emergency — Seek Care Immediately"
                        : result.level === "seeClinicianToday"
                          ? isBn
                            ? "আজই চিকিৎসক দেখান"
                            : "See a Clinician Today"
                          : isBn
                            ? "বাড়িতে নিরাপদ পরিচর্যা"
                            : "Safe Home Care & Monitoring"}
                    </h2>
                    <p className="mt-2 text-sm leading-relaxed text-[#173C38]">
                      {isBn ? result.reasonBn : result.reasonEn}
                    </p>
                  </div>

                  {/* Smart Triage Timeline */}
                  <div className="rounded-2xl border border-[#D6E5E1] bg-[#F8FBFA] p-4">
                    <p className="text-xs font-bold uppercase tracking-wide text-[#536C68]">
                      {isBn ? "পরবর্তী করণীয় ধাপ" : "Smart Care Timeline"}
                    </p>
                    <div className="mt-3 grid grid-cols-1 gap-2.5 sm:grid-cols-3">
                      <div className="rounded-xl border border-[#D6E5E1] bg-white p-3">
                        <p className="text-[11px] font-bold text-[#006B60]">
                          1. {isBn ? "এখনই" : "Immediate"}
                        </p>
                        <p className="mt-1 text-xs text-[#173C38]">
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
                      <div className="rounded-xl border border-[#D6E5E1] bg-white p-3">
                        <p className="text-[11px] font-bold text-[#006B60]">
                          2. {isBn ? "ক্লিনিশিয়ান সিঙ্ক" : "Clinician Sync"}
                        </p>
                        <p className="mt-1 text-xs text-[#173C38]">
                          {isBn
                            ? "কেসটি ডিভাইসে সংরক্ষিত হয়েছে; অনলাইনে গেলে চিকিৎসকের রিভিউয়ের জন্য সিঙ্ক করুন।"
                            : "Saved on-device. Sync when online so a clinician can review and follow up."}
                        </p>
                      </div>
                      <div className="rounded-xl border border-[#D6E5E1] bg-white p-3">
                        <p className="text-[11px] font-bold text-[#006B60]">
                          3. {isBn ? "সতর্কতা" : "Re-evaluate"}
                        </p>
                        <p className="mt-1 text-xs text-[#173C38]">
                          {isBn
                            ? "লক্ষণ বাড়লে বা নতুন বিপদচিহ্ন দেখা দিলে অবিলম্বে জরুরি সেবা নিন।"
                            : "If symptoms worsen or any new danger sign appears, escalate immediately."}
                        </p>
                      </div>
                    </div>
                  </div>

                  {/* WHO Citation */}
                  <div className="rounded-2xl border border-[#D6E5E1] bg-[#EAF5F2] p-4">
                    <p className="text-[11px] font-bold uppercase tracking-wide text-[#006B60]">
                      {isBn ? "WHO নির্দেশিকা সূত্র" : "WHO Guideline Citation"}
                    </p>
                    <p className="mt-1 text-xs font-semibold text-[#173C38]">
                      {result.guidelineSource} — {result.sectionCitation}
                    </p>
                  </div>

                  {/* Expandable Safety Audit */}
                  <div className="rounded-2xl border border-[#D6E5E1] bg-white">
                    <button
                      type="button"
                      onClick={() => setAuditOpen((prev) => !prev)}
                      className="flex w-full items-center justify-between px-4 py-3 text-left text-xs font-bold text-[#173C38]"
                    >
                      <span>
                        🛡️{" "}
                        {isBn
                          ? "সেফটি অডিট (Deterministic Rule Engine)"
                          : "Safety Audit (Deterministic Rule Engine)"}
                      </span>
                      <span className="text-[#006B60]">
                        {auditOpen ? "▲" : "▼"}
                      </span>
                    </button>
                    {auditOpen && (
                      <div className="space-y-1.5 border-t border-[#D6E5E1] px-4 py-3 text-xs text-[#536C68]">
                        <p>
                          •{" "}
                          <span className="font-semibold text-[#173C38]">
                            {result.ruleLocked
                              ? "Emergency rule locked — AI cannot downgrade this result."
                              : "Evaluated by deterministic WHO rules with 0% under-triage on 45/45 vignettes."}
                          </span>
                        </p>
                        <p>
                          • No diagnoses generated; zero medication names or
                          dosages output.
                        </p>
                        <p>
                          • Ran 100% client-side in &lt; 1 ms (works in Airplane
                          Mode).
                        </p>
                        <p>
                          • Clinician Review Flag:{" "}
                          <span className="font-semibold text-[#173C38]">
                            {result.needsClinicianReview ? "Flagged" : "Standard"}
                          </span>
                        </p>
                      </div>
                    )}
                  </div>

                  {/* Sync Feedback */}
                  {syncMessage && (
                    <div className="flex flex-wrap items-center justify-between gap-2 rounded-xl border border-[#006B60]/25 bg-[#EAF5F2] px-4 py-2.5 text-xs font-semibold text-[#006B60]">
                      <span>{syncMessage}</span>
                      <Link href="/portal" className="underline">
                        Open Clinician Portal →
                      </Link>
                    </div>
                  )}

                  {/* Primary Action Buttons */}
                  <div className="grid grid-cols-1 gap-2.5 sm:grid-cols-2">
                    {result.level === "emergency" && (
                      <button
                        type="button"
                        onClick={() => setCall999Open(true)}
                        className="rounded-xl bg-[#B3261E] px-4 py-3 text-sm font-bold text-white transition hover:bg-[#911e18]"
                      >
                        📞 {isBn ? "জরুরি ৯৯৯ কল করুন" : "Call 999 Emergency"}
                      </button>
                    )}

                    <button
                      type="button"
                      onClick={() => setScreen("facilities")}
                      className="rounded-xl bg-[#006B60] px-4 py-3 text-sm font-bold text-white transition hover:bg-[#00584f]"
                    >
                      🏥 {isBn ? "নিকটস্থ হাসপাতাল দেখুন" : "Find Nearest Facility"}
                    </button>

                    <button
                      type="button"
                      onClick={handleSyncNow}
                      className="rounded-xl border border-[#006B60] bg-white px-4 py-3 text-sm font-semibold text-[#006B60] transition hover:bg-[#EAF5F2]"
                    >
                      {activeCaseSynced
                        ? isBn
                          ? "✓ ক্লিনিশিয়ান পোর্টালে সিঙ্কড"
                          : "✓ Synced to Clinician Portal"
                        : isBn
                          ? "ক্লিনিশিয়ান পোর্টালে সিঙ্ক করুন"
                          : "Sync to Clinician Portal"}
                    </button>

                    <button
                      type="button"
                      onClick={() => resetAssessment("who")}
                      className="rounded-xl border border-[#D6E5E1] bg-[#F2F8F6] px-4 py-3 text-sm font-semibold text-[#173C38] transition hover:bg-[#EAF5F2]"
                    >
                      ↺ {isBn ? "নতুন যাচাই শুরু করুন" : "New Assessment"}
                    </button>
                  </div>
                </div>
              )}

              {/* 6. NEARBY FACILITIES SCREEN */}
              {screen === "facilities" && (
                <div className="space-y-4">
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <div>
                      <h2 className="text-xl font-bold text-[#173C38]">
                        {isBn ? "নিকটস্থ স্বাস্থ্যকেন্দ্র" : "Nearest Health Facilities"}
                      </h2>
                      <p className="text-xs text-[#536C68]">
                        {isBn ? origin.labelBn : origin.labelEn}
                        {offlineMode
                          ? isBn
                            ? " • অফলাইন ডাটাবেস"
                            : " • Offline Bundled Dataset"
                          : liveOsmFacilities.length > 0
                            ? isBn
                              ? ` • লাইভ OpenStreetMap (${liveOsmFacilities.length}+)`
                              : ` • Live OpenStreetMap (${liveOsmFacilities.length} nearby)`
                            : ""}
                      </p>
                    </div>

                    <button
                      type="button"
                      onClick={handleUseMyGps}
                      className="rounded-xl border border-[#006B60] bg-[#EAF5F2] px-3 py-2 text-xs font-bold text-[#006B60] hover:bg-[#d7ebe6]"
                    >
                      📍 {isBn ? "আমার GPS ব্যবহার করুন" : "Use My GPS"}
                    </button>
                  </div>

                  {gpsStatus && (
                    <div className="rounded-xl border border-[#825500]/25 bg-[#FFF0D2] px-3.5 py-2 text-xs text-[#825500]">
                      {gpsStatus}
                    </div>
                  )}

                  {/* Quick District Selector for Judges */}
                  <div>
                    <p className="mb-1.5 text-[11px] font-semibold uppercase tracking-wide text-[#536C68]">
                      {isBn
                        ? "অথবা বাংলাদেশের জেলা প্রিভিউ করুন:"
                        : "Or preview local routing in a Bangladesh district:"}
                    </p>
                    <div className="flex flex-wrap gap-1.5">
                      {TEST_LOCATIONS.map((loc) => (
                        <button
                          key={loc.id}
                          type="button"
                          onClick={() => {
                            setGpsStatus(null);
                            setOrigin({
                              lat: loc.lat,
                              lon: loc.lon,
                              labelBn: `${loc.labelBn} • ৫০ কিমি এর মধ্যে`,
                              labelEn: `${loc.labelEn} • Within 50 km radius`,
                              isGps: false,
                            });
                          }}
                          className="rounded-full border border-[#D6E5E1] bg-[#F2F8F6] px-3 py-1 text-xs font-semibold text-[#173C38] hover:border-[#006B60] hover:bg-[#EAF5F2]"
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
                        className={`rounded-full px-3.5 py-1 text-xs font-semibold transition ${
                          facilityFilter === tab.id
                            ? "bg-[#006B60] text-white"
                            : "border border-[#D6E5E1] bg-white text-[#536C68] hover:bg-[#EAF5F2]"
                        }`}
                      >
                        {isBn ? tab.bn : tab.en}
                      </button>
                    ))}
                  </div>

                  {loadingFacilities && (
                    <p className="text-xs text-[#536C68]">
                      {isBn
                        ? "OpenStreetMap থেকে কাছাকাছি হাসপাতাল ও ফার্মেসি খোঁজা হচ্ছে..."
                        : "Fetching live nearby hospitals, clinics & pharmacies from OpenStreetMap..."}
                    </p>
                  )}

                  <div className="max-h-[420px] space-y-2.5 overflow-y-auto pr-1">
                    {nearbyFacilities.slice(0, 15).map((f) => (
                      <div
                        key={f.id}
                        className="rounded-2xl border border-[#D6E5E1] bg-[#F8FBFA] p-4"
                      >
                        <div className="flex flex-wrap items-start justify-between gap-2">
                          <div>
                            <div className="flex items-center gap-2">
                              <span className="rounded-md bg-[#EAF5F2] px-2 py-0.5 text-[10px] font-bold uppercase text-[#006B60]">
                                {f.type}
                              </span>
                              <span className="text-xs font-bold text-[#006B60]">
                                {f.distanceKm.toFixed(1)} km · ~{f.travelTimeMin} min
                              </span>
                            </div>
                            <p className="mt-1 text-sm font-bold text-[#173C38]">
                              {isBn ? f.nameBn : f.nameEn}
                            </p>
                            {f.address && (
                              <p className="text-xs text-[#536C68]">
                                {f.address}
                              </p>
                            )}
                          </div>

                          <div className="flex items-center gap-2">
                            {f.phone && (
                              <a
                                href={`tel:${f.phone}`}
                                className="rounded-lg border border-[#D6E5E1] bg-white px-2.5 py-1.5 text-xs font-semibold text-[#173C38] hover:bg-[#EAF5F2]"
                              >
                                📞 {isBn ? "কল" : "Call"}
                              </a>
                            )}
                            <a
                              href={`https://www.google.com/maps/dir/?api=1&destination=${f.lat},${f.lon}`}
                              target="_blank"
                              rel="noopener noreferrer"
                              className="rounded-lg bg-[#006B60] px-3 py-1.5 text-xs font-semibold text-white hover:bg-[#00584f]"
                            >
                              {isBn ? "দিকনির্দেশনা →" : "Directions →"}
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
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <div>
                      <h2 className="text-xl font-bold text-[#173C38]">
                        {isBn ? "কেস ইতিহাস ও সিঙ্ক" : "Case History & Sync"}
                      </h2>
                      <p className="text-xs text-[#536C68]">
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
                      className="rounded-xl bg-[#006B60] px-4 py-2 text-xs font-bold text-white hover:bg-[#00584f]"
                    >
                      ↻ {isBn ? "এখনই সিঙ্ক করুন" : "Sync Now"}
                    </button>
                  </div>

                  {syncMessage && (
                    <div className="flex flex-wrap items-center justify-between gap-2 rounded-xl border border-[#006B60]/25 bg-[#EAF5F2] px-3.5 py-2.5 text-xs font-semibold text-[#006B60]">
                      <span>{syncMessage}</span>
                      <Link href="/portal" className="underline">
                        Open Clinician Portal →
                      </Link>
                    </div>
                  )}

                  <div className="space-y-3">
                    {historyCases.map((item) => (
                      <div
                        key={item.id}
                        className="rounded-2xl border border-[#D6E5E1] bg-[#F8FBFA] p-4"
                      >
                        <div className="flex flex-wrap items-center justify-between gap-2">
                          <div className="flex flex-wrap items-center gap-2">
                            <TriageBadge level={item.level} />
                            <span
                              className={`rounded-full px-2.5 py-0.5 text-[11px] font-semibold ${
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
                                  : "Pending Sync"}
                            </span>
                          </div>
                          <span className="text-[11px] text-[#536C68]">
                            {new Date(item.created_at).toLocaleString()}
                          </span>
                        </div>

                        <p className="mt-2 text-xs leading-relaxed text-[#173C38]">
                          {item.reason}
                        </p>

                        {item.clinician_decision && (
                          <div className="mt-2.5 rounded-xl border border-[#226C39]/25 bg-[#E7F4E9] p-3 text-xs text-[#173C38]">
                            <p className="font-bold capitalize text-[#226C39]">
                              Clinician Decision: {item.clinician_decision}
                            </p>
                            {item.clinician_note && (
                              <p className="mt-1 text-[#173C38]">
                                Note: {item.clinician_note}
                              </p>
                            )}
                          </div>
                        )}

                        {item.sync_status === "synced" && (
                          <div className="mt-2.5 flex justify-end">
                            <Link
                              href={`/case?id=${encodeURIComponent(item.id)}`}
                              className="text-xs font-semibold text-[#006B60] hover:underline"
                            >
                              Review in Clinician Portal →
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

        {/* Right Sidebar: Judge Quick-Test Scenarios & Architecture Highlights */}
        <aside className="space-y-4 lg:col-span-4">
          <div className="rounded-2xl border border-[#D6E5E1] bg-white p-5">
            <h3 className="text-sm font-bold text-[#173C38]">
              ⚡ 1-Click Judge Scenarios
            </h3>
            <p className="mt-1 text-xs text-[#536C68]">
              Jump straight to a verified WHO triage scenario or walk through
              step-by-step on the left.
            </p>

            <div className="mt-3.5 space-y-2.5">
              <button
                type="button"
                onClick={() => runPresetDemo("emergency")}
                className="w-full rounded-xl border border-[#B3261E]/25 bg-[#FCE9E7]/70 p-3 text-left transition hover:bg-[#FCE9E7]"
              >
                <p className="text-xs font-bold text-[#B3261E]">
                  1. Emergency (IMCI Child)
                </p>
                <p className="mt-0.5 text-[11px] text-[#536C68]">
                  Child with fever + unable to drink/breastfeed → Rule locked
                </p>
              </button>

              <button
                type="button"
                onClick={() => runPresetDemo("maternal")}
                className="w-full rounded-xl border border-[#825500]/25 bg-[#FFF0D2]/70 p-3 text-left transition hover:bg-[#FFF0D2]"
              >
                <p className="text-xs font-bold text-[#825500]">
                  2. Maternal Uncertainty Escalation
                </p>
                <p className="mt-0.5 text-[11px] text-[#536C68]">
                  Pregnant + headache + &quot;Unsure&quot; → Safe escalation + review flag
                </p>
              </button>

              <button
                type="button"
                onClick={() => runPresetDemo("homecare")}
                className="w-full rounded-xl border border-[#226C39]/25 bg-[#E7F4E9]/70 p-3 text-left transition hover:bg-[#E7F4E9]"
              >
                <p className="text-xs font-bold text-[#226C39]">
                  3. Safe Home Care (Adult)
                </p>
                <p className="mt-0.5 text-[11px] text-[#536C68]">
                  Mild fever &amp; cough started today, zero danger signs
                </p>
              </button>
            </div>
          </div>

          <div className="rounded-2xl border border-[#D6E5E1] bg-white p-5">
            <h3 className="text-sm font-bold text-[#173C38]">
              🔄 Test the Full Round-Trip
            </h3>
            <ol className="mt-2.5 space-y-2 text-xs text-[#536C68]">
              <li>
                <span className="font-bold text-[#006B60]">1.</span> Toggle{" "}
                <strong className="text-[#173C38]">Simulated Offline Mode</strong>{" "}
                ON and run any triage scenario.
              </li>
              <li>
                <span className="font-bold text-[#006B60]">2.</span> Switch back
                Online and tap{" "}
                <strong className="text-[#173C38]">Sync to Clinician Portal</strong>.
              </li>
              <li>
                <span className="font-bold text-[#006B60]">3.</span> Open{" "}
                <Link href="/portal" className="font-semibold text-[#006B60] underline">
                  Clinician Portal
                </Link>
                , confirm or override the case with a note, then check{" "}
                <strong className="text-[#173C38]">History</strong> here.
              </li>
            </ol>

            <div className="mt-4 flex flex-col gap-2">
              <Link
                href="/portal"
                className="rounded-xl bg-[#006B60] px-4 py-2.5 text-center text-xs font-bold text-white hover:bg-[#00584f]"
              >
                Open Clinician Portal →
              </Link>
              <Link
                href="/eval"
                className="rounded-xl border border-[#D6E5E1] bg-[#F2F8F6] px-4 py-2.5 text-center text-xs font-semibold text-[#173C38] hover:bg-[#EAF5F2]"
              >
                View 45/45 Safety &amp; Eval Metrics →
              </Link>
            </div>
          </div>
        </aside>
      </div>

      {/* 999 Emergency Call Modal */}
      {call999Open && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="w-full max-w-sm rounded-2xl border border-[#B3261E]/30 bg-white p-6 shadow-xl">
            <p className="text-xs font-bold uppercase tracking-wide text-[#B3261E]">
              Bangladesh National Emergency Service
            </p>
            <h3 className="mt-1 text-xl font-bold text-[#173C38]">
              {isBn ? "জরুরি অ্যাম্বুলেন্স: ৯৯৯" : "Emergency Call: 999"}
            </h3>
            <p className="mt-2 text-xs leading-relaxed text-[#536C68]">
              {isBn
                ? "মোবাইল ডিভাইস থেকে নিচের বাটনে ট্যাপ করলে সরাসরি ৯৯৯ ডায়ালার খুলবে।"
                : "On a mobile device, tapping Dial 999 launches your phone dialer immediately."}
            </p>
            <div className="mt-5 flex gap-2.5">
              <a
                href="tel:999"
                className="flex-1 rounded-xl bg-[#B3261E] px-4 py-2.5 text-center text-sm font-bold text-white hover:bg-[#911e18]"
              >
                📞 Dial 999
              </a>
              <button
                type="button"
                onClick={() => setCall999Open(false)}
                className="rounded-xl border border-[#D6E5E1] px-4 py-2.5 text-sm font-semibold text-[#173C38] hover:bg-[#F2F8F6]"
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
