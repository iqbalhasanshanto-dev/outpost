"use client";

import React, { useEffect, useState } from "react";
import { TopNav } from "@/components/top-nav";
import { PatientTriageApp } from "@/components/patient-triage-app";
import { getClinicianSession, type ClinicianSession } from "@/lib/api";

/**
 * Unified Outpost Live Web App landing page (`/`).
 *
 * Hosts the full interactive Patient Triage App right on the root route, with
 * TopNav linking directly to the Clinician Portal (`/portal`) and Safety & Eval (`/eval`).
 */
export default function OutpostLiveWebPage() {
  const [session, setSession] = useState<ClinicianSession | null>(null);

  useEffect(() => {
    setSession(getClinicianSession());
  }, []);

  return (
    <div className="min-h-screen bg-[#F2F8F6]">
      <TopNav session={session} />
      <main className="pb-12">
        <PatientTriageApp />
      </main>
    </div>
  );
}
