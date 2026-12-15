"use client";

import React, { useCallback, useEffect, useMemo, useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { TopNav } from "@/components/top-nav";
import { TriageBadge } from "@/components/triage-badge";
import {
  fetchCases,
  fetchEvalSummary,
  getClinicianSession,
  type CaseItem,
  type ClinicianSession,
  type EvalSummaryResponse,
} from "@/lib/api";

/**
 * Safety Evaluation & Clinician Override Audit page.
 */
export default function SafetyEvalPage() {
  const router = useRouter();
  const [session, setSession] = useState<ClinicianSession | null>(null);
  const [cases, setCases] = useState<CaseItem[]>([]);
  const [evalSummary, setEvalSummary] = useState<EvalSummaryResponse | null>(
    null
  );
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const loadAuditData = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [caseData, summaryData] = await Promise.all([
        fetchCases(),
        fetchEvalSummary(),
      ]);
      setCases(caseData);
      setEvalSummary(summaryData);
    } catch (err) {
      if (err instanceof Error && err.message.includes("session expired")) {
        router.replace("/login");
        return;
      }
      setError(
        err instanceof Error
          ? err.message
          : "Could not reach the Outpost backend"
      );
    } finally {
      setLoading(false);
    }
  }, [router]);

  useEffect(() => {
    const active = getClinicianSession();
    if (!active) {
      router.replace("/login");
      return;
    }
    setSession(active);
    void loadAuditData();
  }, [router, loadAuditData]);

  const auditStats = useMemo(() => {
    const reviewed = cases.filter((c) => c.clinician_decision !== null);
    const confirmed = reviewed.filter(
      (c) => c.clinician_decision === "confirmed"
    );
    const overridden = reviewed.filter(
      (c) => c.clinician_decision === "overridden"
    );
    const overrideRate =
      reviewed.length > 0
        ? ((overridden.length / reviewed.length) * 100).toFixed(1)
        : "0.0";
    return {
      total: cases.length,
      reviewedCount: reviewed.length,
      confirmedCount: confirmed.length,
      overriddenCount: overridden.length,
      overrideRate,
      overriddenCases: overridden,
    };
  }, [cases]);

  if (!session) {
    return null;
  }

  const totalVignettes = evalSummary?.total_vignettes ?? 60;
  const breakdown = evalSummary?.breakdown ?? {
    emergency: 25,
    seeClinicianToday: 20,
    homeCare: 15,
  };

  return (
    <div className="min-h-screen bg-[#FAFAFA]">
      <TopNav session={session} />

      <main className="mx-auto max-w-6xl px-4 py-8 sm:px-6">
        <div className="flex flex-col gap-4 sm:flex-row sm:items-end sm:justify-between">
          <div>
            <h1 className="text-2xl font-medium tracking-tight text-[#171717]">
              Safety evaluation and clinician audit
            </h1>
            <p className="mt-1 text-sm text-[#525252]">
              Live vignette safety metrics from{" "}
              <code className="font-mono text-xs text-[#171717]">eval/</code>{" "}
              and clinician override disagreement tracking
            </p>
          </div>
          <Link
            href="/portal"
            className="inline-flex items-center justify-center rounded-lg border border-[#E5E5E5] bg-white px-4 py-2 text-xs font-medium text-[#171717] transition-colors duration-150 hover:bg-[#F4F4F5]"
          >
            Back to queue
          </Link>
        </div>

        {/* Vignette disclaimer */}
        <div className="mt-6 rounded-xl border border-[#825500]/20 bg-[#FFF0D2] p-4 text-xs leading-relaxed text-[#825500]">
          <span className="font-medium">Evaluation scope:</span> Metrics below
          are loaded from{" "}
          <span className="font-mono tabular-nums">{totalVignettes}</span>{" "}
          synthetic clinical vignettes (
          <span className="font-mono tabular-nums">{breakdown.emergency}</span>{" "}
          Emergency,{" "}
          <span className="font-mono tabular-nums">
            {breakdown.seeClinicianToday}
          </span>{" "}
          See clinician today,{" "}
          <span className="font-mono tabular-nums">{breakdown.homeCare}</span>{" "}
          Home care) in{" "}
          <code className="font-mono">eval/vignettes.json</code>. Vignette
          testing demonstrates rule-engine safety, not clinical validation.
        </div>

        {/* Live Vignette Safety Metrics */}
        <h2 className="mt-8 text-base font-medium text-[#171717]">
          On-device triage and backend RAG guardrail metrics
        </h2>
        <div className="mt-3 grid grid-cols-2 gap-4 sm:grid-cols-3">
          {(evalSummary?.metrics ?? []).map((metric) => (
            <div
              key={metric.label}
              className="rounded-xl border border-[#E5E5E5] bg-white p-5"
            >
              <p className="text-xs text-[#737373]">{metric.label}</p>
              <p className="mt-2 font-mono text-2xl font-medium tabular-nums text-[#006B60]">
                {metric.value}
              </p>
              <p className="mt-2 text-xs text-[#525252]">{metric.detail}</p>
            </div>
          ))}
        </div>

        {/* Live Clinician Override Audit */}
        <div className="mt-8 flex items-center justify-between">
          <h2 className="text-base font-medium text-[#171717]">
            Live clinician oversight and disagreement audit
          </h2>
          <button
            type="button"
            onClick={() => void loadAuditData()}
            disabled={loading}
            className="rounded-lg border border-[#E5E5E5] bg-white px-3 py-2 text-xs font-medium text-[#171717] transition-colors duration-150 hover:bg-[#F4F4F5] disabled:opacity-60"
          >
            {loading ? "Refreshing..." : "Refresh"}
          </button>
        </div>

        {error && (
          <div className="mt-4 rounded-xl border border-[#B3261E]/20 bg-[#FCE9E7] p-4 text-xs text-[#B3261E]">
            {error}
          </div>
        )}

        <div className="mt-3 grid grid-cols-2 gap-4 sm:grid-cols-4">
          <AuditMetricCard
            label="Total synced cases"
            value={String(auditStats.total)}
          />
          <AuditMetricCard
            label="Reviewed cases"
            value={String(auditStats.reviewedCount)}
          />
          <AuditMetricCard
            label="Confirmed"
            value={String(auditStats.confirmedCount)}
            accent="text-[#226C39]"
          />
          <AuditMetricCard
            label="Override rate"
            value={`${auditStats.overrideRate}% (${auditStats.overriddenCount})`}
            accent="text-[#825500]"
          />
        </div>

        {/* Recent Overridden Cases with Original -> Final Triage Audit Trail */}
        <div className="mt-6 rounded-xl border border-[#E5E5E5] bg-white p-5">
          <h3 className="text-sm font-medium text-[#171717]">
            Clinician overrides for rule calibration
          </h3>
          {auditStats.overriddenCases.length === 0 ? (
            <p className="mt-2 text-xs leading-relaxed text-[#525252]">
              No clinician overrides recorded yet. When a clinician overrides a
              triage level in Case detail, the original vs. final disagreement
              appears here for future rule calibration.
            </p>
          ) : (
            <div className="mt-4 space-y-2">
              {auditStats.overriddenCases.map((item) => (
                <Link
                  key={item.id}
                  href={`/case?id=${encodeURIComponent(item.id)}`}
                  className="flex flex-col gap-2 rounded-lg border border-[#E5E5E5] bg-[#FAFAFA] p-3 transition-colors duration-150 hover:border-[#006B60] sm:flex-row sm:items-center sm:justify-between"
                >
                  <div className="flex flex-wrap items-center gap-2">
                    {item.original_level && (
                      <>
                        <span className="text-xs text-[#737373]">
                          Original:
                        </span>
                        <TriageBadge level={item.original_level} />
                        <span className="text-xs text-[#737373]">
                          updated to
                        </span>
                      </>
                    )}
                    <TriageBadge level={item.level} />
                    <span className="text-xs text-[#171717]">
                      {item.clinician_note || "No note provided"}
                    </span>
                  </div>
                  <span className="text-xs font-medium text-[#006B60]">
                    Inspect case
                  </span>
                </Link>
              ))}
            </div>
          )}
        </div>
      </main>
    </div>
  );
}

function AuditMetricCard({
  label,
  value,
  accent = "text-[#171717]",
}: {
  label: string;
  value: string;
  accent?: string;
}) {
  return (
    <div className="rounded-xl border border-[#E5E5E5] bg-white p-4">
      <p className="text-xs text-[#737373]">{label}</p>
      <p
        className={`mt-2 font-mono text-xl font-medium tabular-nums ${accent}`}
      >
        {value}
      </p>
    </div>
  );
}
