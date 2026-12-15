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
          : "Could not reach the Outpost backend."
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
    emergency: 15,
    seeClinicianToday: 15,
    homeCare: 15,
  };

  return (
    <div className="min-h-screen bg-[#F2F8F6]">
      <TopNav session={session} />

      <main className="mx-auto max-w-6xl px-4 py-6 sm:px-6">
        <div className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
          <div>
            <h1 className="text-2xl font-bold text-[#173C38]">
              Safety Evaluation &amp; Clinician Audit
            </h1>
            <p className="mt-1 text-sm text-[#536C68]">
              Live vignette safety metrics from{" "}
              <code className="font-mono">eval/</code> and clinician override
              disagreement tracking.
            </p>
          </div>
          <Link
            href="/portal"
            className="inline-flex items-center justify-center rounded-xl border border-[#006B60] bg-white px-4 py-2 text-sm font-semibold text-[#006B60] transition hover:bg-[#EAF5F2]"
          >
            Back to Queue
          </Link>
        </div>

        {/* Vignette disclaimer */}
        <div className="mt-5 rounded-2xl border border-[#825500]/25 bg-[#FFF0D2] p-4 text-xs text-[#825500]">
          <span className="font-bold">Evaluation Scope:</span> Metrics below are
          loaded from {totalVignettes} synthetic clinical vignettes (
          {breakdown.emergency} Emergency, {breakdown.seeClinicianToday}{" "}
          See-a-Clinician-Today, {breakdown.homeCare} Home Care) in{" "}
          <code className="font-mono">eval/vignettes.json</code>. Vignette
          testing demonstrates rule-engine safety, not clinical validation.
        </div>

        {/* Live Vignette Safety Metrics */}
        <h2 className="mt-6 text-base font-bold text-[#173C38]">
          On-Device Triage &amp; Backend RAG Guardrail Metrics
        </h2>
        <div className="mt-3 grid grid-cols-2 gap-3 sm:grid-cols-3">
          {(evalSummary?.metrics ?? []).map((metric) => (
            <div
              key={metric.label}
              className="rounded-2xl border border-[#D6E5E1] bg-white p-4"
            >
              <p className="text-xs font-medium text-[#536C68]">
                {metric.label}
              </p>
              <p className="mt-1 text-2xl font-bold text-[#006B60]">
                {metric.value}
              </p>
              <p className="mt-1 text-xs text-[#536C68]">{metric.detail}</p>
            </div>
          ))}
        </div>

        {/* Live Clinician Override Audit */}
        <div className="mt-8 flex items-center justify-between">
          <h2 className="text-base font-bold text-[#173C38]">
            Live Clinician Oversight &amp; Disagreement Audit
          </h2>
          <button
            type="button"
            onClick={() => void loadAuditData()}
            disabled={loading}
            className="rounded-lg border border-[#D6E5E1] bg-white px-3 py-1.5 text-xs font-semibold text-[#006B60] transition hover:bg-[#EAF5F2] disabled:opacity-60"
          >
            {loading ? "Refreshing..." : "Refresh"}
          </button>
        </div>

        {error && (
          <div className="mt-3 rounded-2xl border border-[#B3261E]/25 bg-[#FCE9E7] p-4 text-xs text-[#B3261E]">
            {error}
          </div>
        )}

        <div className="mt-3 grid grid-cols-2 gap-3 sm:grid-cols-4">
          <AuditMetricCard
            label="Total Synced Cases"
            value={String(auditStats.total)}
          />
          <AuditMetricCard
            label="Reviewed Cases"
            value={String(auditStats.reviewedCount)}
          />
          <AuditMetricCard
            label="Confirmed"
            value={String(auditStats.confirmedCount)}
            accent="text-[#226C39]"
          />
          <AuditMetricCard
            label="Override Rate"
            value={`${auditStats.overrideRate}% (${auditStats.overriddenCount})`}
            accent="text-[#825500]"
          />
        </div>

        {/* Recent Overridden Cases with Original -> Final Triage Audit Trail */}
        <div className="mt-5 rounded-2xl border border-[#D6E5E1] bg-white p-5">
          <h3 className="text-sm font-bold text-[#173C38]">
            Clinician Overrides for Rule Calibration
          </h3>
          {auditStats.overriddenCases.length === 0 ? (
            <p className="mt-2 text-xs text-[#536C68]">
              No clinician overrides recorded yet. When a clinician overrides a
              triage level in Case Detail, the original vs. final disagreement
              appears here for future rule calibration.
            </p>
          ) : (
            <div className="mt-3 space-y-2.5">
              {auditStats.overriddenCases.map((item) => (
                <Link
                  key={item.id}
                  href={`/case?id=${encodeURIComponent(item.id)}`}
                  className="flex flex-col gap-2 rounded-xl border border-[#D6E5E1] bg-[#F2F8F6] p-3 transition hover:border-[#006B60] sm:flex-row sm:items-center sm:justify-between"
                >
                  <div className="flex flex-wrap items-center gap-2">
                    {item.original_level && (
                      <>
                        <span className="text-[11px] font-semibold text-[#536C68]">
                          Original:
                        </span>
                        <TriageBadge level={item.original_level} />
                        <span className="text-xs font-medium text-[#536C68]">
                          updated to
                        </span>
                      </>
                    )}
                    <TriageBadge level={item.level} />
                    <span className="text-xs font-medium text-[#173C38]">
                      {item.clinician_note || "No note provided"}
                    </span>
                  </div>
                  <span className="text-xs font-semibold text-[#006B60]">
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
  accent = "text-[#173C38]",
}: {
  label: string;
  value: string;
  accent?: string;
}) {
  return (
    <div className="rounded-2xl border border-[#D6E5E1] bg-white p-4">
      <p className="text-xs font-medium text-[#536C68]">{label}</p>
      <p className={`mt-1 text-xl font-bold ${accent}`}>{value}</p>
    </div>
  );
}
