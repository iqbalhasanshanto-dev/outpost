"use client";

import React, { useCallback, useEffect, useMemo, useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { TopNav } from "@/components/top-nav";
import { TriageBadge } from "@/components/triage-badge";
import {
  FOR_WHOM_LABELS,
  IS_STANDALONE_WEB_DEMO,
  fetchCases,
  getClinicianSession,
  parseStringArray,
  type CaseItem,
  type ClinicianSession,
} from "@/lib/api";

type QueueFilter = "all" | "needs_review" | "emergency" | "reviewed";

function sortCasesByUrgency(cases: CaseItem[]): CaseItem[] {
  const levelRank = (level: string): number => {
    if (level === "emergency") return 0;
    if (level === "seeClinicianToday") return 1;
    return 2;
  };

  return [...cases].sort((a, b) => {
    const rankDiff = levelRank(a.level) - levelRank(b.level);
    if (rankDiff !== 0) return rankDiff;
    if (a.needs_review !== b.needs_review) {
      return a.needs_review ? -1 : 1;
    }
    return new Date(b.created_at).getTime() - new Date(a.created_at).getTime();
  });
}

/**
 * Clinician Flagged Triage Queue page (`/portal`).
 */
export default function ClinicianPortalPage() {
  const router = useRouter();
  const [session, setSession] = useState<ClinicianSession | null>(null);
  const [cases, setCases] = useState<CaseItem[]>([]);
  const [filter, setFilter] = useState<QueueFilter>("all");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const loadQueue = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const data = await fetchCases();
      setCases(sortCasesByUrgency(data));
    } catch (err) {
      setError(
        err instanceof Error
          ? err.message
          : "Could not load the triage queue"
      );
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    const active = getClinicianSession();
    if (!active) {
      router.replace("/login");
      return;
    }
    setSession(active);
    void loadQueue();
  }, [router, loadQueue]);

  const counts = useMemo(() => {
    return {
      all: cases.length,
      needs_review: cases.filter((c) => c.needs_review).length,
      emergency: cases.filter((c) => c.level === "emergency").length,
      reviewed: cases.filter((c) => c.clinician_decision !== null).length,
    };
  }, [cases]);

  const filteredCases = useMemo(() => {
    switch (filter) {
      case "needs_review":
        return cases.filter((c) => c.needs_review);
      case "emergency":
        return cases.filter((c) => c.level === "emergency");
      case "reviewed":
        return cases.filter((c) => c.clinician_decision !== null);
      default:
        return cases;
    }
  }, [cases, filter]);

  if (!session) {
    return null;
  }

  return (
    <div className="min-h-screen bg-[#FAFAFA]">
      <TopNav session={session} />

      <main className="mx-auto max-w-6xl px-4 py-8 sm:px-6">
        {IS_STANDALONE_WEB_DEMO && (
          <div className="mb-6 flex flex-col gap-3 rounded-xl border border-[#E5E5E5] bg-white px-4 py-3 text-xs text-[#525252] sm:flex-row sm:items-center sm:justify-between">
            <p>
              <span className="font-medium text-[#171717]">
                Live browser sync active:
              </span>{" "}
              Any case synced from the{" "}
              <Link href="/" className="font-medium text-[#006B60] underline">
                Patient app
              </Link>{" "}
              appears here immediately. Confirm or override a case to sync back
              to Patient history.
            </p>
            <Link
              href="/"
              className="shrink-0 rounded-lg bg-[#006B60] px-3 py-2 text-center font-medium text-white transition-colors duration-150 hover:bg-[#00584f]"
            >
              Open patient triage
            </Link>
          </div>
        )}

        <div className="flex flex-col gap-4 sm:flex-row sm:items-end sm:justify-between">
          <div>
            <h1 className="text-2xl font-medium tracking-tight text-[#171717]">
              Flagged triage queue
            </h1>
            <p className="mt-1 text-sm text-[#525252]">
              Synced offline assessments prioritized by emergency risk and
              review flags
            </p>
          </div>
          <button
            type="button"
            onClick={() => void loadQueue()}
            disabled={loading}
            className="inline-flex items-center justify-center rounded-lg border border-[#E5E5E5] bg-white px-4 py-2 text-xs font-medium text-[#171717] transition-colors duration-150 hover:bg-[#F4F4F5] disabled:opacity-60"
          >
            {loading ? "Refreshing..." : "Refresh queue"}
          </button>
        </div>

        <div className="mt-6 grid grid-cols-2 gap-4 sm:grid-cols-4">
          <SummaryCard label="Total synced" value={counts.all} />
          <SummaryCard
            label="Needs review"
            value={counts.needs_review}
            accent="text-[#825500]"
          />
          <SummaryCard
            label="Emergency"
            value={counts.emergency}
            accent="text-[#B3261E]"
          />
          <SummaryCard
            label="Reviewed"
            value={counts.reviewed}
            accent="text-[#226C39]"
          />
        </div>

        <div className="mt-6 flex flex-wrap gap-2">
          {(
            [
              { key: "all", label: "All", count: counts.all },
              {
                key: "needs_review",
                label: "Needs review",
                count: counts.needs_review,
              },
              { key: "emergency", label: "Emergency", count: counts.emergency },
              { key: "reviewed", label: "Reviewed", count: counts.reviewed },
            ] as const
          ).map((pill) => {
            const active = filter === pill.key;
            return (
              <button
                key={pill.key}
                type="button"
                onClick={() => setFilter(pill.key)}
                className={`inline-flex items-center gap-2 rounded-lg px-3 py-2 text-xs font-medium transition-colors duration-150 ${
                  active
                    ? "bg-[#006B60] text-white"
                    : "border border-[#E5E5E5] bg-white text-[#525252] hover:bg-[#F4F4F5] hover:text-[#171717]"
                }`}
              >
                <span>{pill.label}</span>
                <span
                  className={`font-mono tabular-nums ${
                    active ? "text-white/80" : "text-[#737373]"
                  }`}
                >
                  {pill.count}
                </span>
              </button>
            );
          })}
        </div>

        <div className="mt-6 space-y-3">
          {error && (
            <div className="rounded-xl border border-[#B3261E]/20 bg-[#FCE9E7] p-4 text-sm text-[#B3261E]">
              <p className="font-medium">Failed to load queue</p>
              <p className="mt-1 text-xs">{error}</p>
            </div>
          )}

          {!loading && !error && filteredCases.length === 0 && (
            <div className="rounded-xl border border-[#E5E5E5] bg-white p-8 text-center">
              <p className="text-base font-medium text-[#171717]">
                No cases match this filter
              </p>
              <p className="mt-1 text-sm text-[#525252]">
                Synced cases from the Outpost Patient app will appear here
              </p>
            </div>
          )}

          {filteredCases.map((item) => {
            const symptoms = parseStringArray(item.symptoms_json);
            const redFlags = parseStringArray(item.red_flags_json);
            const createdLabel = new Date(item.created_at).toLocaleString();

            return (
              <Link
                key={item.id}
                href={`/case?id=${encodeURIComponent(item.id)}`}
                className="block rounded-xl border border-[#E5E5E5] bg-white p-5 transition-colors duration-150 hover:border-[#006B60]"
              >
                <div className="flex flex-wrap items-center justify-between gap-2">
                  <div className="flex flex-wrap items-center gap-2">
                    <TriageBadge level={item.level} />
                    <span className="rounded-md bg-[#F4F4F5] px-2 py-1 text-xs font-medium text-[#525252]">
                      {FOR_WHOM_LABELS[item.for_whom] ?? item.for_whom}
                    </span>
                    {item.needs_review && (
                      <span className="rounded-md bg-[#FFF0D2] px-2 py-1 text-xs font-medium text-[#825500]">
                        Needs review
                      </span>
                    )}
                  </div>

                  <div className="flex items-center gap-3 text-xs">
                    {item.clinician_decision ? (
                      <span className="rounded-md bg-[#E7F4E9] px-2 py-1 font-medium capitalize text-[#226C39]">
                        {item.clinician_decision}
                      </span>
                    ) : (
                      <span className="text-[#737373]">Pending review</span>
                    )}
                    <span className="font-mono tabular-nums text-[#737373]">
                      {createdLabel}
                    </span>
                  </div>
                </div>

                <p className="mt-3 text-sm text-[#171717]">{item.reason}</p>

                <div className="mt-3 flex flex-wrap gap-2">
                  {symptoms.map((symptom) => (
                    <span
                      key={symptom}
                      className="rounded-md border border-[#E5E5E5] bg-[#FAFAFA] px-2 py-1 text-xs text-[#525252]"
                    >
                      {symptom.replaceAll("_", " ")}
                    </span>
                  ))}
                  {redFlags.map((flag) => (
                    <span
                      key={flag}
                      className="rounded-md border border-[#B3261E]/20 bg-[#FCE9E7] px-2 py-1 text-xs font-medium text-[#B3261E]"
                    >
                      Red flag: {flag.replaceAll("_", " ")}
                    </span>
                  ))}
                </div>

                <div className="mt-4 flex items-center justify-between border-t border-[#E5E5E5] pt-3 text-xs text-[#737373]">
                  <span className="font-mono">{item.citation}</span>
                  <span className="font-medium text-[#006B60]">
                    Inspect and review
                  </span>
                </div>
              </Link>
            );
          })}
        </div>
      </main>
    </div>
  );
}

function SummaryCard({
  label,
  value,
  accent = "text-[#171717]",
}: {
  label: string;
  value: number;
  accent?: string;
}) {
  return (
    <div className="rounded-xl border border-[#E5E5E5] bg-white p-4">
      <p className="text-xs text-[#737373]">{label}</p>
      <p
        className={`mt-2 font-mono text-2xl font-medium tabular-nums ${accent}`}
      >
        {value}
      </p>
    </div>
  );
}
