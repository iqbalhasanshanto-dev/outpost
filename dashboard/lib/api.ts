/**
 * API client and clinician session helpers for the Outpost Clinician Portal.
 *
 * Communicates with the FastAPI backend configured via `NEXT_PUBLIC_API_URL`
 * (defaulting to `http://localhost:8000`).
 */

export type TriageLevel = "emergency" | "seeClinicianToday" | "homeCare";
export type ForWhom = "myself" | "child" | "pregnant";
export type ClinicianDecision = "confirmed" | "overridden";

/** Case payload returned by FastAPI `GET /cases` and `GET /cases/{id}`. */
export interface CaseItem {
  id: string;
  created_at: string;
  for_whom: ForWhom | string;
  symptoms_json: string;
  answers_json: string;
  red_flags_json: string;
  original_level?: TriageLevel | string | null;
  level: TriageLevel | string;
  reason: string;
  citation: string;
  needs_review: boolean;
  sync_status: string;
  clinician_decision: ClinicianDecision | string | null;
  clinician_note: string | null;
  reviewed_at: string | null;
}

/** Metric item returned by `GET /eval/summary`. */
export interface EvalMetricItem {
  label: string;
  value: string;
  detail: string;
}

/** Response payload returned by `GET /eval/summary`. */
export interface EvalSummaryResponse {
  total_vignettes: number;
  breakdown: {
    emergency: number;
    seeClinicianToday: number;
    homeCare: number;
  };
  metrics: EvalMetricItem[];
}

/** Clinician session stored in browser sessionStorage and cookie. */
export interface ClinicianSession {
  email: string;
  name: string;
  token: string;
}

/** Request body for `PATCH /cases/{id}/review`. */
export interface CaseReviewPayload {
  decision: ClinicianDecision;
  new_level?: TriageLevel;
  note?: string;
}

export const API_BASE_URL =
  process.env.NEXT_PUBLIC_API_URL?.replace(/\/+$/, "") ||
  "http://localhost:8000";

const SESSION_STORAGE_KEY = "outpost_clinician_session";
const SESSION_COOKIE_NAME = "outpost_clinician_token";

/** Single source of truth for patient category labels across dashboard views. */
export const FOR_WHOM_LABELS: Record<string, string> = {
  myself: "Adult (Myself)",
  child: "Child (IMCI)",
  pregnant: "Pregnant (Maternal)",
};

/** True only when the deployment explicitly enables demo pre-fill mode. */
export const IS_DEMO_MODE = process.env.NEXT_PUBLIC_DEMO_MODE === "true";

/** Demo clinician credentials used only when `NEXT_PUBLIC_DEMO_MODE=true`. */
export const DEMO_CLINICIAN = {
  email: process.env.NEXT_PUBLIC_DEMO_EMAIL || "clinician@outpost.local",
  password: process.env.NEXT_PUBLIC_DEMO_PASSWORD || "demo-clinician-password",
  name: "Dr. Ayesha Rahman",
} as const;

/**
 * Authenticates a clinician against FastAPI `POST /auth/login`.
 */
export async function loginClinician(
  email: string,
  password: string
): Promise<ClinicianSession> {
  const trimmedEmail = email.trim().toLowerCase();
  if (!trimmedEmail || !password) {
    throw new Error("Email and password are required.");
  }

  let res: Response;
  try {
    res = await fetch(`${API_BASE_URL}/auth/login`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ email: trimmedEmail, password }),
    });
  } catch {
    throw new Error(
      `Could not reach Outpost backend at ${API_BASE_URL}. Make sure FastAPI is running.`
    );
  }

  if (res.status === 401 || res.status === 403) {
    throw new Error("Invalid clinician email or password.");
  }
  if (!res.ok) {
    throw new Error(`Sign-in failed (${res.status}).`);
  }

  const data = (await res.json()) as {
    token: string;
    name: string;
    email: string;
  };
  const session: ClinicianSession = {
    email: data.email,
    name: data.name,
    token: data.token,
  };
  persistSession(session);
  return session;
}

function persistSession(session: ClinicianSession): void {
  if (typeof window === "undefined") return;
  window.sessionStorage.setItem(SESSION_STORAGE_KEY, JSON.stringify(session));
  document.cookie = `${SESSION_COOKIE_NAME}=${encodeURIComponent(
    session.token
  )}; path=/; SameSite=Lax`;
}

/** Returns the active clinician session from `sessionStorage`, or `null`. */
export function getClinicianSession(): ClinicianSession | null {
  if (typeof window === "undefined") return null;
  const raw = window.sessionStorage.getItem(SESSION_STORAGE_KEY);
  if (!raw) return null;
  try {
    return JSON.parse(raw) as ClinicianSession;
  } catch (err) {
    console.warn("[Outpost] Clearing corrupt clinician session JSON:", err);
    window.sessionStorage.removeItem(SESSION_STORAGE_KEY);
    return null;
  }
}

/** Clears the active clinician session from `sessionStorage` and cookies. */
export function logoutClinician(): void {
  if (typeof window === "undefined") return;
  window.sessionStorage.removeItem(SESSION_STORAGE_KEY);
  document.cookie = `${SESSION_COOKIE_NAME}=; path=/; max-age=0`;
}

function authHeaders(extra?: Record<string, string>): Record<string, string> {
  const session = getClinicianSession();
  const headers: Record<string, string> = { ...(extra ?? {}) };
  if (session?.token) {
    headers["Authorization"] = `Bearer ${session.token}`;
  }
  return headers;
}

function handleAuthFailure(status: number): void {
  if (status === 401 || status === 403) {
    logoutClinician();
    throw new Error("Clinician session expired. Please sign in again.");
  }
}

/** Fetches synced cases from `GET /cases` with optional filters. */
export async function fetchCases(options?: {
  needsReview?: boolean;
  level?: TriageLevel;
}): Promise<CaseItem[]> {
  const params = new URLSearchParams();
  if (options?.needsReview !== undefined) {
    params.set("needs_review", String(options.needsReview));
  }
  if (options?.level) {
    params.set("level", options.level);
  }

  const query = params.toString();
  const url = `${API_BASE_URL}/cases${query ? `?${query}` : ""}`;
  const res = await fetch(url, {
    cache: "no-store",
    headers: authHeaders(),
  });
  handleAuthFailure(res.status);
  if (!res.ok) {
    throw new Error(`Failed to fetch cases (${res.status}).`);
  }
  return (await res.json()) as CaseItem[];
}

/** Fetches a single triage case from `GET /cases/{id}`. */
export async function fetchCaseById(caseId: string): Promise<CaseItem> {
  const res = await fetch(`${API_BASE_URL}/cases/${encodeURIComponent(caseId)}`, {
    cache: "no-store",
    headers: authHeaders(),
  });
  handleAuthFailure(res.status);
  if (!res.ok) {
    throw new Error(`Case not found (${res.status}).`);
  }
  return (await res.json()) as CaseItem;
}

/** Submits a clinician Confirm or Override review via `PATCH /cases/{id}/review`. */
export async function submitCaseReview(
  caseId: string,
  payload: CaseReviewPayload
): Promise<CaseItem> {
  const res = await fetch(
    `${API_BASE_URL}/cases/${encodeURIComponent(caseId)}/review`,
    {
      method: "PATCH",
      headers: authHeaders({ "Content-Type": "application/json" }),
      body: JSON.stringify(payload),
    }
  );
  handleAuthFailure(res.status);
  if (!res.ok) {
    throw new Error(`Failed to submit review (${res.status}).`);
  }
  return (await res.json()) as CaseItem;
}

/** Fetches live evaluation summary metrics from `GET /eval/summary`. */
export async function fetchEvalSummary(): Promise<EvalSummaryResponse> {
  const res = await fetch(`${API_BASE_URL}/eval/summary`, {
    cache: "no-store",
    headers: authHeaders(),
  });
  handleAuthFailure(res.status);
  if (!res.ok) {
    throw new Error(`Failed to fetch evaluation summary (${res.status}).`);
  }
  return (await res.json()) as EvalSummaryResponse;
}

/** Safely parses a JSON string array from `symptoms_json` or `red_flags_json`. */
export function parseStringArray(rawJson: string): string[] {
  try {
    const parsed: unknown = JSON.parse(rawJson);
    if (Array.isArray(parsed)) {
      return parsed.filter((item): item is string => typeof item === "string");
    }
    return [];
  } catch (err) {
    console.warn("[Outpost] Failed to parse JSON string array:", err);
    return [];
  }
}
