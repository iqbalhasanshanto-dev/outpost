"use client";

import React, { useEffect, useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { IconChevronLeft } from "@/components/icons";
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
        err instanceof Error ? err.message : "Unable to sign in right now"
      );
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <main className="flex min-h-screen flex-col items-center justify-center bg-[#FAFAFA] px-4 py-12">
      <div className="w-full max-w-md rounded-2xl border border-[#E5E5E5] bg-white p-8 shadow-[0_1px_2px_rgba(0,0,0,0.04)]">
        <div className="mb-6 flex items-center justify-between">
          <div className="flex items-center gap-3">
            <img
              src="/outpost-logo.png"
              alt="Outpost"
              className="h-10 w-10 rounded-xl border border-[#E5E5E5] bg-white object-cover"
            />
            <div>
              <h1 className="text-lg font-semibold tracking-tight text-[#171717]">
                outpost
              </h1>
              <p className="text-xs text-[#737373]">
                Clinician triage review portal
              </p>
            </div>
          </div>
          <Link
            href="/"
            className="inline-flex items-center gap-1 text-xs font-medium text-[#525252] transition-colors duration-150 hover:text-[#171717]"
          >
            <IconChevronLeft className="h-4 w-4" />
            Patient app
          </Link>
        </div>

        <h2 className="text-lg font-medium text-[#171717]">Clinician sign in</h2>
        <p className="mt-1 text-sm text-[#525252]">
          Review flagged offline triage cases and confirm or override urgency
        </p>

        <form onSubmit={handleSubmit} className="mt-6 space-y-4">
          <div>
            <label
              htmlFor="email"
              className="block text-xs font-medium text-[#525252]"
            >
              Email
            </label>
            <input
              id="email"
              type="email"
              required
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              className="mt-2 w-full rounded-lg border border-[#E5E5E5] bg-white px-3 py-2 text-sm text-[#171717] transition-colors duration-150 focus:border-[#006B60] focus:outline-none"
              placeholder="clinician@outpost.local"
            />
          </div>

          <div>
            <label
              htmlFor="password"
              className="block text-xs font-medium text-[#525252]"
            >
              Password
            </label>
            <input
              id="password"
              type="password"
              required
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              className="mt-2 w-full rounded-lg border border-[#E5E5E5] bg-white px-3 py-2 text-sm text-[#171717] transition-colors duration-150 focus:border-[#006B60] focus:outline-none"
              placeholder="Password"
            />
          </div>

          {error && (
            <div className="rounded-lg border border-[#B3261E]/20 bg-[#FCE9E7] px-3 py-2 text-xs font-medium text-[#B3261E]">
              {error}
            </div>
          )}

          <button
            type="submit"
            disabled={submitting}
            className="w-full rounded-lg bg-[#006B60] px-4 py-3 text-sm font-medium text-white transition-colors duration-150 hover:bg-[#00584f] disabled:opacity-60"
          >
            {submitting
              ? "Signing in..."
              : IS_STANDALONE_WEB_DEMO
                ? "Sign in as demo clinician"
                : "Sign in to queue"}
          </button>
        </form>

        {IS_DEMO_MODE && (
          <div className="mt-6 rounded-xl border border-[#E5E5E5] bg-[#F4F4F5] p-4 text-xs text-[#525252]">
            <p className="font-medium text-[#171717]">
              Demo clinician credentials
            </p>
            <p className="mt-2">
              Email:{" "}
              <code className="font-mono text-[#171717]">
                {DEMO_CLINICIAN.email}
              </code>
            </p>
            <p className="mt-1">
              Password:{" "}
              <code className="font-mono text-[#171717]">
                {DEMO_CLINICIAN.password}
              </code>
            </p>
          </div>
        )}
      </div>
    </main>
  );
}
