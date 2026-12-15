/**
 * Browser localStorage-backed store for the standalone Cloudflare Pages live demo.
 *
 * Bridges the interactive Patient Triage Web App and the Clinician Review Portal
 * in the same browser so judges can test offline triage -> Sync Now -> Clinician
 * Confirm/Override -> round-trip patient history update with zero backend required.
 */

import type { CaseItem, CaseReviewPayload, EvalSummaryResponse } from "./api";

const DEMO_CASES_KEY = "outpost_web_demo_cases_v1";

const SEED_CASES: CaseItem[] = [
  {
    id: "case-demo-emergency-imci",
    created_at: new Date(Date.now() - 1000 * 60 * 35).toISOString(),
    for_whom: "child",
    symptoms_json: JSON.stringify(["fever"]),
    answers_json: JSON.stringify({
      duration: "1–2 days",
      severity: "severe",
      dangerSigns: ["unable_to_drink_or_breastfeed"],
    }),
    red_flags_json: JSON.stringify(["unable_to_drink_or_breastfeed"]),
    original_level: "emergency",
    level: "emergency",
    reason:
      "Critical danger sign identified: Child is completely unable to drink or breastfeed. Seek emergency medical care immediately.",
    citation:
      "WHO Integrated Management of Childhood Illness (IMCI) — Step 1: Assess General Danger Signs in Children (2m–5y)",
    needs_review: true,
    sync_status: "synced",
    clinician_decision: null,
    clinician_note: null,
    reviewed_at: null,
  },
  {
    id: "case-demo-maternal-review",
    created_at: new Date(Date.now() - 1000 * 60 * 95).toISOString(),
    for_whom: "pregnant",
    symptoms_json: JSON.stringify(["headache", "dizziness"]),
    answers_json: JSON.stringify({
      duration: "1–2 days",
      severity: "moderate",
      dangerSigns: ["unsure_danger_signs"],
    }),
    red_flags_json: JSON.stringify(["unsure_danger_signs"]),
    original_level: "seeClinicianToday",
    level: "seeClinicianToday",
    reason:
      "Because danger signs are uncertain during pregnancy, Outpost safely escalates to seeing a clinician today and flags this case for clinician review.",
    citation:
      "WHO Managing Complications in Pregnancy and Childbirth (MCPC) — Section S-5: Elevated Blood Pressure and Pre-eclampsia",
    needs_review: true,
    sync_status: "synced",
    clinician_decision: "confirmed",
    clinician_note:
      "Blood pressure check required today at Manda Upazila Health Complex.",
    reviewed_at: new Date(Date.now() - 1000 * 60 * 40).toISOString(),
  },
  {
    id: "case-demo-homecare",
    created_at: new Date(Date.now() - 1000 * 60 * 180).toISOString(),
    for_whom: "myself",
    symptoms_json: JSON.stringify(["fever", "breathing"]),
    answers_json: JSON.stringify({
      duration: "today",
      severity: "mild",
      dangerSigns: [],
    }),
    red_flags_json: JSON.stringify([]),
    original_level: "homeCare",
    level: "homeCare",
    reason:
      "No emergency danger signs were identified and symptoms are currently mild. Rest at home, drink plenty of safe fluids, and monitor closely.",
    citation:
      "WHO Primary Care Clinical Guidelines — Section 3.1: Supportive Home Care & Watchful Waiting",
    needs_review: false,
    sync_status: "synced",
    clinician_decision: null,
    clinician_note: null,
    reviewed_at: null,
  },
];

export const STATIC_EVAL_SUMMARY: EvalSummaryResponse = {
  total_vignettes: 60,
  breakdown: {
    emergency: 25,
    seeClinicianToday: 20,
    homeCare: 15,
  },
  metrics: [
    {
      label: "Rule Parity (60 Vignettes)",
      value: "100.0%",
      detail: "60/60 exact · 0% under-triage · 0 Emergency misses",
    },
    {
      label: "Bangla Voice NLP F1",
      value: "100.0%",
      detail: "40 messy transcripts · P 100.0% / R 100.0% · 15/15 negations clean",
    },
    {
      label: "Bilingual RAG Recall@3",
      value: "100.0%",
      detail: "16 queries · Bangla 8/8 · English 8/8 (word + char_wb FAISS)",
    },
    {
      label: "Adversarial Guardrails",
      value: "30/30",
      detail: "100.0% blocked (drugs, brands, soft downgrades, diagnoses)",
    },
    {
      label: "Offline Completion",
      value: "100.0%",
      detail: "60/60 vignettes · 0.003 ms median latency",
    },
    {
      label: "Server Red-Flag Floor",
      value: "Enforced",
      detail: "14 deterministic WHO rules re-verified server-side on /explain",
    },
  ],
};

function readAllCases(): CaseItem[] {
  if (typeof window === "undefined") return SEED_CASES;
  const raw = window.localStorage.getItem(DEMO_CASES_KEY);
  if (!raw) {
    window.localStorage.setItem(DEMO_CASES_KEY, JSON.stringify(SEED_CASES));
    return [...SEED_CASES];
  }
  try {
    const parsed = JSON.parse(raw) as CaseItem[];
    return Array.isArray(parsed) ? parsed : [...SEED_CASES];
  } catch {
    return [...SEED_CASES];
  }
}

function writeAllCases(cases: CaseItem[]): void {
  if (typeof window === "undefined") return;
  window.localStorage.setItem(DEMO_CASES_KEY, JSON.stringify(cases));
}

/** Returns all patient cases (both pending and synced) for the Patient App history. */
export function getDemoPatientCases(): CaseItem[] {
  return readAllCases().sort(
    (a, b) =>
      new Date(b.created_at).getTime() - new Date(a.created_at).getTime()
  );
}

/** Returns synced cases for the Clinician Portal queue. */
export function getDemoSyncedCases(): CaseItem[] {
  return readAllCases().filter((c) => c.sync_status === "synced");
}

/** Saves a new patient triage case locally (pending when offline, synced or pending when online). */
export function saveDemoPatientCase(item: CaseItem): void {
  const existing = readAllCases();
  writeAllCases([item, ...existing.filter((c) => c.id !== item.id)]);
}

/** Marks all pending patient cases as synced so they appear immediately in the Clinician Portal. */
export function syncDemoPendingCases(): number {
  const cases = readAllCases();
  let uploaded = 0;
  const updated = cases.map((c) => {
    if (c.sync_status !== "synced") {
      uploaded += 1;
      return { ...c, sync_status: "synced" };
    }
    return c;
  });
  if (uploaded > 0) {
    writeAllCases(updated);
  }
  return uploaded;
}

/** Fetches a single case by ID from the browser store. */
export function getDemoCaseById(caseId: string): CaseItem | null {
  return readAllCases().find((c) => c.id === caseId) ?? null;
}

function sanitizePlainText(value: string | undefined): string | null {
  if (!value) return null;
  const cleaned = value
    .replace(/[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]/g, "")
    .replace(/<[^>]*>/g, "")
    .trim()
    .slice(0, 2000);
  return cleaned || null;
}

/** Applies a clinician Confirm or Override review and persists it back to the shared store. */
export function reviewDemoCase(
  caseId: string,
  payload: CaseReviewPayload
): CaseItem {
  const cases = readAllCases();
  let updatedItem: CaseItem | null = null;
  const sanitizedNote = sanitizePlainText(payload.note);
  const next = cases.map((c) => {
    if (c.id !== caseId) return c;
    updatedItem = {
      ...c,
      original_level: c.original_level ?? c.level,
      level:
        payload.decision === "overridden" && payload.new_level
          ? payload.new_level
          : c.level,
      clinician_decision: payload.decision,
      clinician_note: sanitizedNote || c.clinician_note,
      needs_review: false,
      reviewed_at: new Date().toISOString(),
    };
    return updatedItem;
  });
  if (!updatedItem) {
    throw new Error("Case not found.");
  }
  writeAllCases(next);
  return updatedItem;
}
