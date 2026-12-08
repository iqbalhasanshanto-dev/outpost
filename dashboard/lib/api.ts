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
  level: TriageLevel | string;
  reason: string;
  citation: string;
  needs_review: boolean;
  sync_status: string;
  clinician_decision: ClinicianDecision | string | null;
  clinician_note: string | null;
  reviewed_at: string | null;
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

/** Demo clinician credentials matching `backend/.env.example`. */
export const DEMO_CLINICIAN = {
  email: "clinician@outpost.local",
  password: "demo-clinician-password",
  name: "Dr. Ayesha Rahman",
} as const;

/**
 * Authenticates a clinician against `POST /auth/login` when available,
 * falling back to the seeded demo clinician check for hackathon setups.
 */
export async function loginClinician(
  email: string,
  password: string
): Promise<ClinicianSession> {
  const trimmedEmail = email.trim().toLowerCase();
  if (!trimmedEmail || !password) {
    throw new Error("Email and password are required.");
  }

  // Try backend /auth/login if present; fall back cleanly on 404/network.
  try {
    const res = await fetch(`${API_BASE_URL}/auth/login`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ email: trimmedEmail, password }),
    });
    if (res.ok) {
      const data = (await res.json()) as {
        token?: string;
        name?: string;
        email?: string;
      };
      const session: ClinicianSession = {
        email: data.email || trimmedEmail,
        name: data.name || DEMO_CLINICIAN.name,
        token: data.token || "clinician-session-token",
      };
      persistSession(session);
      return session;
    }
    if (res.status === 401 || res.status === 403) {
      throw new Error("Invalid clinician email or password.");
    }
  } catch (err) {
    if (err instanceof Error && err.message.includes("Invalid clinician")) {
      throw err;
    }
  }

  // Demo credential fallback when /auth/login is not yet mounted.
  if (
    trimmedEmail === DEMO_CLINICIAN.email &&
    password === DEMO_CLINICIAN.password
  ) {
    const session: ClinicianSession = {
      email: DEMO_CLINICIAN.email,
      name: DEMO_CLINICIAN.name,
      token: "demo-clinician-token",
    };
    persistSession(session);
    return session;
  }

  throw new Error("Invalid clinician email or password.");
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
  } catch {
    return null;
  }
}

/** Clears the active clinician session from `sessionStorage` and cookies. */
export function logoutClinician(): void {
  if (typeof window === "undefined") return;
  window.sessionStorage.removeItem(SESSION_STORAGE_KEY);
  document.cookie = `${SESSION_COOKIE_NAME}=; path=/; max-age=0`;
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
  const res = await fetch(url, { cache: "no-store" });
  if (!res.ok) {
    throw new Error(`Failed to fetch cases (${res.status}).`);
  }
  return (await res.json()) as CaseItem[];
}

/** Fetches a single triage case from `GET /cases/{id}`. */
export async function fetchCaseById(caseId: string): Promise<CaseItem> {
  const res = await fetch(`${API_BASE_URL}/cases/${encodeURIComponent(caseId)}`, {
    cache: "no-store",
  });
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
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(payload),
    }
  );
  if (!res.ok) {
    throw new Error(`Failed to submit review (${res.status}).`);
  }
  return (await res.json()) as CaseItem;
}

/** Safely parses a JSON string array from `symptoms_json` or `red_flags_json`. */
export function parseStringArray(rawJson: string): string[] {
  try {
    const parsed: unknown = JSON.parse(rawJson);
    if (Array.isArray(parsed)) {
      return parsed.filter((item): item is string => typeof item === "string");
    }
    return [];
  } catch {
    return [];
  }
}
