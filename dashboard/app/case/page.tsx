"use client";

import React, { Suspense, useCallback, useEffect, useState } from "react";
import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { IconChevronLeft } from "@/components/icons";
import { TopNav } from "@/components/top-nav";
import { TriageBadge } from "@/components/triage-badge";
import {
  FOR_WHOM_LABELS,
  fetchCaseById,
  getClinicianSession,
  parseStringArray,
  submitCaseReview,
  type CaseItem,
  type ClinicianSession,
  type TriageLevel,
} from "@/lib/api";

const LEVEL_OPTIONS: ReadonlyArray<{ value: TriageLevel; label: string }> = [
  { value: "emergency", label: "Emergency" },
  { value: "seeClinicianToday", label: "See a clinician today" },
  { value: "homeCare", label: "Home care" },
];

interface ParsedAnswers {
  duration?: string;
  severity?: string;
  dangerSigns?: string[];
}

function parseAnswersJson(raw: string): ParsedAnswers {
  try {
    const parsed: unknown = JSON.parse(raw);
    if (parsed && typeof parsed === "object" && !Array.isArray(parsed)) {
      return parsed as ParsedAnswers;
    }
    return {};
  } catch (err) {
    console.warn("[Outpost] Failed to parse case answers_json:", err);
    return {};
  }
}

function CaseDetailContent() {
  const searchParams = useSearchParams();
  const router = useRouter();
  const caseId = searchParams.get("id") ?? "";

  const [session, setSession] = useState<ClinicianSession | null>(null);
  const [caseItem, setCaseItem] = useState<CaseItem | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [overrideLevel, setOverrideLevel] =
    useState<TriageLevel>("seeClinicianToday");
  const [clinicianNote, setClinicianNote] = useState("");
  const [submitting, setSubmitting] = useState(false);
  const [feedback, setFeedback] = useState<{
    type: "success" | "error";
    message: string;
  } | null>(null);

  const loadCase = useCallback(async () => {
    if (!caseId) {
      setError("No case ID provided in URL");
      setLoading(false);
      return;
    }
    setLoading(true);
    setError(null);
    try {
      const data = await fetchCaseById(caseId);
      setCaseItem(data);
      if (
        data.level === "emergency" ||
        data.level === "seeClinicianToday" ||
        data.level === "homeCare"
      ) {
        setOverrideLevel(data.level);
      }
      if (data.clinician_note) {
        setClinicianNote(data.clinician_note);
      }
    } catch (err) {
      setError(
        err instanceof Error ? err.message : "Could not load case details"
      );
    } finally {
      setLoading(false);
    }
  }, [caseId]);

  useEffect(() => {
    const active = getClinicianSession();
    if (!active) {
      router.replace("/login");
      return;
    }
    setSession(active);
    void loadCase();
  }, [router, loadCase]);

  async function handleConfirm() {
    if (!caseItem) return;
    setFeedback(null);
    setSubmitting(true);
    try {
      const updated = await submitCaseReview(caseItem.id, {
        decision: "confirmed",
        note: clinicianNote.trim() || undefined,
      });
      setCaseItem(updated);
      setFeedback({
        type: "success",
        message:
          "Triage urgency confirmed. Decision is now synced back to Patient case history.",
      });
    } catch (err) {
      setFeedback({
        type: "error",
        message:
          err instanceof Error ? err.message : "Failed to confirm triage",
      });
    } finally {
      setSubmitting(false);
    }
  }

  async function handleOverride(e: React.FormEvent) {
    e.preventDefault();
    if (!caseItem) return;

    if (!clinicianNote.trim()) {
      setFeedback({
        type: "error",
        message: "A clinician note is required when overriding triage urgency",
      });
      return;
    }

    setFeedback(null);
    setSubmitting(true);
    try {
      const updated = await submitCaseReview(caseItem.id, {
        decision: "overridden",
        new_level: overrideLevel,
        note: clinicianNote.trim(),
      });
      setCaseItem(updated);
      setFeedback({
        type: "success",
        message:
          "Triage urgency overridden and saved. Decision is now synced back to Patient case history.",
      });
    } catch (err) {
      setFeedback({
        type: "error",
        message:
          err instanceof Error ? err.message : "Failed to submit override",
      });
    } finally {
      setSubmitting(false);
    }
  }

  if (!session) {
    return null;
  }

  const symptoms = caseItem ? parseStringArray(caseItem.symptoms_json) : [];
  const redFlags = caseItem ? parseStringArray(caseItem.red_flags_json) : [];
  const answers = caseItem ? parseAnswersJson(caseItem.answers_json) : {};

  return (
    <div className="min-h-screen bg-[#FAFAFA]">
      <TopNav session={session} />

      <main className="mx-auto max-w-4xl px-4 py-8 sm:px-6">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <Link
            href="/portal"
            className="inline-flex items-center gap-1 text-xs font-medium text-[#525252] transition-colors duration-150 hover:text-[#171717]"
          >
            <IconChevronLeft className="h-4 w-4" />
            Back to flagged queue
          </Link>
          <Link
            href="/"
            className="text-xs font-medium text-[#525252] transition-colors duration-150 hover:text-[#171717]"
          >
            View patient app history
          </Link>
        </div>

        {loading && (
          <div className="mt-6 rounded-xl border border-[#E5E5E5] bg-white p-8 text-center text-sm text-[#525252]">
            Loading case details...
          </div>
        )}

        {error && (
          <div className="mt-6 rounded-xl border border-[#B3261E]/20 bg-[#FCE9E7] p-5 text-sm text-[#B3261E]">
            <p className="font-medium">Unable to load case</p>
            <p className="mt-1 text-xs">{error}</p>
          </div>
        )}

        {!loading && !error && caseItem && (
          <div className="mt-4 space-y-6">
            <section className="rounded-2xl border border-[#E5E5E5] bg-white p-6">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <div className="flex flex-wrap items-center gap-2">
                  <TriageBadge level={caseItem.level} />
                  {caseItem.clinician_decision === "overridden" &&
                    caseItem.original_level &&
                    caseItem.original_level !== caseItem.level && (
                      <span className="rounded-md border border-[#825500]/20 bg-[#FFF0D2] px-2 py-1 text-xs font-medium text-[#825500]">
                        Originally: {caseItem.original_level}
                      </span>
                    )}
                  <span className="rounded-md bg-[#F4F4F5] px-2 py-1 text-xs font-medium text-[#525252]">
                    {FOR_WHOM_LABELS[caseItem.for_whom] ?? caseItem.for_whom}
                  </span>
                  {caseItem.needs_review && (
                    <span className="rounded-md bg-[#FFF0D2] px-2 py-1 text-xs font-medium text-[#825500]">
                      Needs review
                    </span>
                  )}
                </div>

                <span className="font-mono text-xs tabular-nums text-[#737373]">
                  {new Date(caseItem.created_at).toLocaleString()}
                </span>
              </div>

              <h1 className="mt-4 text-xl font-medium tracking-tight text-[#171717]">
                Case assessment
              </h1>
              <p className="mt-1 font-mono text-xs text-[#737373]">
                {caseItem.id}
              </p>

              <div className="mt-4 rounded-xl border border-[#E5E5E5] bg-[#FAFAFA] p-4">
                <p className="text-xs font-medium text-[#737373]">
                  Outpost clinical rationale
                </p>
                <p className="mt-2 text-sm leading-relaxed text-[#171717]">
                  {caseItem.reason}
                </p>
              </div>

              <div className="mt-3 rounded-xl border border-[#E5E5E5] bg-[#EEF6F5] p-4">
                <p className="text-xs font-medium text-[#006B60]">
                  WHO guideline citation
                </p>
                <p className="mt-1 font-mono text-xs text-[#171717]">
                  {caseItem.citation}
                </p>
              </div>
            </section>

            <section className="rounded-2xl border border-[#E5E5E5] bg-white p-6">
              <h2 className="text-base font-medium text-[#171717]">
                Patient intake details
              </h2>

              <div className="mt-4 grid grid-cols-1 gap-4 sm:grid-cols-2">
                <div className="rounded-xl border border-[#E5E5E5] bg-[#FAFAFA] p-4">
                  <p className="text-xs text-[#737373]">Duration</p>
                  <p className="mt-1 text-sm font-medium text-[#171717]">
                    {answers.duration ?? "Not specified"}
                  </p>
                </div>
                <div className="rounded-xl border border-[#E5E5E5] bg-[#FAFAFA] p-4">
                  <p className="text-xs text-[#737373]">Reported severity</p>
                  <p className="mt-1 text-sm font-medium capitalize text-[#171717]">
                    {answers.severity ?? "Not specified"}
                  </p>
                </div>
              </div>

              <div className="mt-4">
                <p className="text-xs font-medium text-[#737373]">
                  Reported symptoms
                </p>
                <div className="mt-2 flex flex-wrap gap-2">
                  {symptoms.length === 0 ? (
                    <span className="text-xs text-[#737373]">None recorded</span>
                  ) : (
                    symptoms.map((symptom) => (
                      <span
                        key={symptom}
                        className="rounded-md border border-[#E5E5E5] bg-[#FAFAFA] px-3 py-1 text-xs text-[#171717]"
                      >
                        {symptom.replaceAll("_", " ")}
                      </span>
                    ))
                  )}
                </div>
              </div>

              <div className="mt-4">
                <p className="text-xs font-medium text-[#737373]">
                  Triggered red flags / danger signs
                </p>
                <div className="mt-2 flex flex-wrap gap-2">
                  {redFlags.length === 0 ? (
                    <span className="text-xs text-[#737373]">
                      No red flags triggered
                    </span>
                  ) : (
                    redFlags.map((flag) => (
                      <span
                        key={flag}
                        className="rounded-md border border-[#B3261E]/20 bg-[#FCE9E7] px-3 py-1 text-xs font-medium text-[#B3261E]"
                      >
                        {flag.replaceAll("_", " ")}
                      </span>
                    ))
                  )}
                </div>
              </div>
            </section>

            <section className="rounded-2xl border border-[#E5E5E5] bg-white p-6">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <h2 className="text-base font-medium text-[#171717]">
                  Clinician review and decision
                </h2>
                {caseItem.clinician_decision && (
                  <span className="rounded-md bg-[#E7F4E9] px-3 py-1 text-xs font-medium text-[#226C39]">
                    Status:{" "}
                    <span className="capitalize">
                      {caseItem.clinician_decision}
                    </span>
                    {caseItem.reviewed_by
                      ? ` · ${caseItem.reviewed_by}`
                      : ""}
                    {caseItem.reviewed_at
                      ? ` · ${new Date(caseItem.reviewed_at).toLocaleString()}`
                      : ""}
                  </span>
                )}
              </div>

              {feedback && (
                <div
                  className={`mt-4 rounded-lg border px-4 py-3 text-xs font-medium ${
                    feedback.type === "success"
                      ? "border-[#226C39]/20 bg-[#E7F4E9] text-[#226C39]"
                      : "border-[#B3261E]/20 bg-[#FCE9E7] text-[#B3261E]"
                  }`}
                >
                  {feedback.message}
                </div>
              )}

              <form onSubmit={handleOverride} className="mt-4 space-y-4">
                <div>
                  <label
                    htmlFor="clinician-note"
                    className="block text-xs font-medium text-[#525252]"
                  >
                    Clinician note (required for override)
                  </label>
                  <textarea
                    id="clinician-note"
                    rows={3}
                    value={clinicianNote}
                    onChange={(e) => setClinicianNote(e.target.value)}
                    placeholder="Add clinical reasoning or follow-up note"
                    className="mt-2 w-full rounded-lg border border-[#E5E5E5] bg-white px-3 py-2 text-sm text-[#171717] transition-colors duration-150 focus:border-[#006B60] focus:outline-none"
                  />
                </div>

                <div>
                  <label
                    htmlFor="override-level"
                    className="block text-xs font-medium text-[#525252]"
                  >
                    Override triage urgency level
                  </label>
                  <select
                    id="override-level"
                    value={overrideLevel}
                    onChange={(e) =>
                      setOverrideLevel(e.target.value as TriageLevel)
                    }
                    className="mt-2 w-full rounded-lg border border-[#E5E5E5] bg-white px-3 py-2 text-sm text-[#171717] transition-colors duration-150 focus:border-[#006B60] focus:outline-none"
                  >
                    {LEVEL_OPTIONS.map((opt) => (
                      <option key={opt.value} value={opt.value}>
                        {opt.label}
                      </option>
                    ))}
                  </select>
                </div>

                <div className="flex flex-col gap-3 pt-2 sm:flex-row">
                  <button
                    type="button"
                    disabled={submitting}
                    onClick={() => void handleConfirm()}
                    className="flex-1 rounded-lg bg-[#226C39] px-4 py-3 text-sm font-medium text-white transition-colors duration-150 hover:bg-[#1b572e] disabled:opacity-60"
                  >
                    {submitting ? "Saving..." : "Confirm triage"}
                  </button>
                  <button
                    type="submit"
                    disabled={submitting}
                    className="flex-1 rounded-lg bg-[#006B60] px-4 py-3 text-sm font-medium text-white transition-colors duration-150 hover:bg-[#00584f] disabled:opacity-60"
                  >
                    {submitting ? "Saving..." : "Override triage"}
                  </button>
                </div>
              </form>
            </section>
          </div>
        )}
      </main>
    </div>
  );
}

export default function CaseDetailPage() {
  return (
    <Suspense
      fallback={
        <div className="min-h-screen bg-[#FAFAFA] p-8 text-center text-sm text-[#525252]">
          Loading case assessment...
        </div>
      }
    >
      <CaseDetailContent />
    </Suspense>
  );
}
