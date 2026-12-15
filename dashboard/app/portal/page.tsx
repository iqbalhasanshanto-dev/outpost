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
          : "Could not load the triage queue."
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
    <div className="min-h-screen bg-[#F2F8F6]">
      <TopNav session={session} />

      <main className="mx-auto max-w-6xl px-4 py-6 sm:px-6">
        {IS_STANDALONE_WEB_DEMO && (
          <div className="mb-5 flex flex-col gap-2 rounded-2xl border border-[#006B60]/20 bg-[#EAF5F2] px-4 py-3 text-xs text-[#173C38] sm:flex-row sm:items-center sm:justify-between">
            <p>
              <span className="font-bold text-[#006B60]">
                Live Browser Sync Active:
              </span>{" "}
              Any triage case you sync from the{" "}
              <Link href="/" className="font-semibold text-[#006B60] underline">
                Patient App
              </Link>{" "}
              appears here immediately. Confirm or override a case to see the
              decision sync back to Patient History.
            </p>
            <Link
              href="/"
              className="shrink-0 rounded-lg bg-[#006B60] px-3 py-1.5 text-center font-semibold text-white hover:bg-[#00584f]"
            >
              Open Patient App →
            </Link>
          </div>
        )}

        <div className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
          <div>
            <h1 className="text-2xl font-bold text-[#173C38]">
              Flagged Triage Queue
            </h1>
            <p className="mt-1 text-sm text-[#536C68]">
              Synced offline assessments prioritized by emergency risk and
              review flags.
            </p>
          </div>
          <button
            type="button"
            onClick={() => void loadQueue()}
            disabled={loading}
            className="inline-flex items-center justify-center rounded-xl border border-[#006B60] bg-white px-4 py-2 text-sm font-semibold text-[#006B60] transition hover:bg-[#EAF5F2] disabled:opacity-60"
          >
            {loading ? "Refreshing..." : "Refresh Queue"}
          </button>
        </div>

        <div className="mt-6 grid grid-cols-2 gap-3 sm:grid-cols-4">
          <SummaryCard
            label="Total Synced"
            value={counts.all}
            accent="text-[#006B60]"
          />
          <SummaryCard
            label="Needs Review"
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
              { key: "all", label: `All (${counts.all})` },
              {
                key: "needs_review",
                label: `Needs Review (${counts.needs_review})`,
              },
              { key: "emergency", label: `Emergency (${counts.emergency})` },
              { key: "reviewed", label: `Reviewed (${counts.reviewed})` },
            ] as const
          ).map((pill) => {
            const active = filter === pill.key;
            return (
              <button
                key={pill.key}
                type="button"
                onClick={() => setFilter(pill.key)}
                className={`rounded-full px-4 py-1.5 text-xs font-semibold transition ${
                  active
                    ? "bg-[#006B60] text-white"
                    : "border border-[#D6E5E1] bg-white text-[#536C68] hover:bg-[#EAF5F2]"
                }`}
              >
                {pill.label}
              </button>
            );
          })}
        </div>

        <div className="mt-6 space-y-3">
          {error && (
            <div className="rounded-2xl border border-[#B3261E]/25 bg-[#FCE9E7] p-4 text-sm text-[#B3261E]">
              <p className="font-semibold">Failed to load queue</p>
              <p className="mt-1 text-xs">{error}</p>
            </div>
          )}

          {!loading && !error && filteredCases.length === 0 && (
            <div className="rounded-2xl border border-[#D6E5E1] bg-white p-8 text-center">
              <p className="text-base font-semibold text-[#173C38]">
                No cases match this filter
              </p>
              <p className="mt-1 text-sm text-[#536C68]">
                Synced cases from the Outpost Patient App will appear here.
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
                className="block rounded-2xl border border-[#D6E5E1] bg-white p-5 transition hover:border-[#006B60] hover:shadow-sm"
              >
                <div className="flex flex-wrap items-center justify-between gap-2">
                  <div className="flex flex-wrap items-center gap-2">
                    <TriageBadge level={item.level} />
                    <span className="rounded-full bg-[#EAF5F2] px-2.5 py-1 text-xs font-semibold text-[#006B60]">
                      {FOR_WHOM_LABELS[item.for_whom] ?? item.for_whom}
                    </span>
                    {item.needs_review && (
                      <span className="rounded-full bg-[#FFF0D2] px-2.5 py-1 text-xs font-semibold text-[#825500]">
                        Needs Review
                      </span>
                    )}
                  </div>

                  <div className="flex items-center gap-2 text-xs">
                    {item.clinician_decision ? (
                      <span className="rounded-full bg-[#E7F4E9] px-2.5 py-1 font-semibold capitalize text-[#226C39]">
                        {item.clinician_decision}
                      </span>
                    ) : (
                      <span className="rounded-full border border-[#D6E5E1] bg-[#F2F8F6] px-2.5 py-1 font-medium text-[#536C68]">
                        Pending Review
                      </span>
                    )}
                    <span className="text-[#536C68]">{createdLabel}</span>
                  </div>
                </div>

                <p className="mt-3 text-sm font-medium text-[#173C38]">
                  {item.reason}
                </p>

                <div className="mt-3 flex flex-wrap gap-1.5">
                  {symptoms.map((symptom) => (
                    <span
                      key={symptom}
                      className="rounded-md border border-[#D6E5E1] bg-[#F2F8F6] px-2 py-0.5 text-xs text-[#173C38]"
                    >
                      {symptom.replaceAll("_", " ")}
                    </span>
                  ))}
                  {redFlags.map((flag) => (
                    <span
                      key={flag}
                      className="rounded-md border border-[#B3261E]/25 bg-[#FCE9E7] px-2 py-0.5 text-xs font-semibold text-[#B3261E]"
                    >
                      Red flag: {flag.replaceAll("_", " ")}
                    </span>
                  ))}
                </div>

                <div className="mt-3 flex items-center justify-between border-t border-[#D6E5E1]/60 pt-2.5 text-xs text-[#536C68]">
                  <span>Source: {item.citation}</span>
                  <span className="font-semibold text-[#006B60]">
                    Inspect &amp; Review →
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
  accent,
}: {
  label: string;
  value: number;
  accent: string;
}) {
  return (
    <div className="rounded-2xl border border-[#D6E5E1] bg-white p-4">
      <p className="text-xs font-medium text-[#536C68]">{label}</p>
      <p className={`mt-1 text-2xl font-bold ${accent}`}>{value}</p>
    </div>
  );
}
