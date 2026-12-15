"use client";

import React, { useEffect, useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import {
  DEMO_CLINICIAN,
  IS_DEMO_MODE,
  IS_STANDALONE_WEB_DEMO,
  getClinicianSession,
  loginClinician,
} from "@/lib/api";

/**
 * Clinician login screen for the Outpost web portal.
 *
 * Patients never log in on mobile or web; only reviewing clinicians authenticate here.
 */
export default function LoginPage() {
  const router = useRouter();
  const [email, setEmail] = useState<string>(
    IS_DEMO_MODE ? DEMO_CLINICIAN.email : ""
  );
  const [password, setPassword] = useState<string>(
    IS_DEMO_MODE ? DEMO_CLINICIAN.password : ""
  );
  const [error, setError] = useState<string | null>(null);
  const [submitting, setSubmitting] = useState(false);

  useEffect(() => {
    if (getClinicianSession()) {
      router.replace("/portal");
    }
  }, [router]);

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault();
    setError(null);
    setSubmitting(true);
    try {
      await loginClinician(email, password);
      router.replace("/portal");
    } catch (err) {
      setError(
        err instanceof Error ? err.message : "Unable to sign in right now."
      );
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <main className="flex min-h-screen flex-col items-center justify-center bg-[#F2F8F6] px-4 py-10">
      <div className="w-full max-w-md rounded-2xl border border-[#D6E5E1] bg-white p-8 shadow-sm">
        <div className="mb-6 flex items-center justify-between">
          <div className="flex items-center gap-3">
            <img
              src="/outpost-logo.png"
              alt="Outpost logo"
              className="h-12 w-12 rounded-2xl border border-[#D6E5E1] bg-white object-cover"
            />
            <div>
              <h1 className="text-2xl font-bold tracking-tight text-[#006B60]">
                outpost
              </h1>
              <p className="text-xs font-medium text-[#536C68]">
                Clinician Triage Review Portal
              </p>
            </div>
          </div>
          <Link
            href="/"
            className="rounded-lg border border-[#D6E5E1] bg-[#F2F8F6] px-2.5 py-1 text-xs font-semibold text-[#006B60] hover:bg-[#EAF5F2]"
          >
            ← Patient App
          </Link>
        </div>

        <h2 className="text-lg font-bold text-[#173C38]">Clinician Sign In</h2>
        <p className="mt-1 text-sm text-[#536C68]">
          Review flagged offline triage cases and confirm or override urgency.
        </p>

        <form onSubmit={handleSubmit} className="mt-6 space-y-4">
          <div>
            <label
              htmlFor="email"
              className="block text-xs font-semibold uppercase tracking-wide text-[#536C68]"
            >
              Email
            </label>
            <input
              id="email"
              type="email"
              required
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              className="mt-1.5 w-full rounded-xl border border-[#D6E5E1] bg-white px-3.5 py-2.5 text-sm text-[#173C38] outline-none focus:border-[#006B60] focus:ring-2 focus:ring-[#006B60]/15"
              placeholder="clinician@outpost.local"
            />
          </div>

          <div>
            <label
              htmlFor="password"
              className="block text-xs font-semibold uppercase tracking-wide text-[#536C68]"
            >
              Password
            </label>
            <input
              id="password"
              type="password"
              required
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              className="mt-1.5 w-full rounded-xl border border-[#D6E5E1] bg-white px-3.5 py-2.5 text-sm text-[#173C38] outline-none focus:border-[#006B60] focus:ring-2 focus:ring-[#006B60]/15"
              placeholder="••••••••"
            />
          </div>

          {error && (
            <div className="rounded-xl border border-[#B3261E]/25 bg-[#FCE9E7] px-3.5 py-2.5 text-xs font-medium text-[#B3261E]">
              {error}
            </div>
          )}

          <button
            type="submit"
            disabled={submitting}
            className="w-full rounded-xl bg-[#006B60] px-4 py-3 text-sm font-semibold text-white transition hover:bg-[#00584f] disabled:opacity-60"
          >
            {submitting
              ? "Signing in..."
              : IS_STANDALONE_WEB_DEMO
                ? "Sign in as Demo Clinician"
                : "Sign in to Queue"}
          </button>
        </form>

        {IS_DEMO_MODE && (
          <div className="mt-6 rounded-xl border border-[#D6E5E1] bg-[#EAF5F2] p-3.5 text-xs text-[#173C38]">
            <p className="font-semibold text-[#006B60]">
              Demo Clinician Account (Pre-filled)
            </p>
            <p className="mt-1 text-[#536C68]">
              Email:{" "}
              <code className="font-mono text-[#173C38]">
                {DEMO_CLINICIAN.email}
              </code>
            </p>
            <p className="text-[#536C68]">
              Password:{" "}
              <code className="font-mono text-[#173C38]">
                {DEMO_CLINICIAN.password}
              </code>
            </p>
          </div>
        )}
      </div>
    </main>
  );
}
