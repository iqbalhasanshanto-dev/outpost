"use client";

import React from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { logoutClinician, type ClinicianSession } from "@/lib/api";

interface TopNavProps {
  /** Currently authenticated clinician session, if any. */
  session: ClinicianSession | null;
}

/**
 * Top navigation header for the Outpost Clinician Portal.
 */
export function TopNav({ session }: TopNavProps) {
  const router = useRouter();

  function handleLogout() {
    logoutClinician();
    router.replace("/login");
  }

  return (
    <header className="border-b border-[#D6E5E1] bg-white">
      <div className="mx-auto flex max-w-6xl items-center justify-between px-4 py-3 sm:px-6">
        <Link href="/" className="flex items-center gap-3">
          <div className="flex h-9 w-9 items-center justify-center rounded-xl bg-[#EAF5F2] text-xl font-bold text-[#006B60]">
            +
          </div>
          <div>
            <span className="text-lg font-bold tracking-tight text-[#006B60]">
              outpost
            </span>
            <span className="ml-2 rounded-md bg-[#EAF5F2] px-2 py-0.5 text-xs font-semibold text-[#006B60]">
              Clinician Portal
            </span>
          </div>
        </Link>

        {session && (
          <div className="flex items-center gap-4">
            <nav className="flex items-center gap-2">
              <Link
                href="/"
                className="rounded-lg px-3 py-1.5 text-xs font-semibold text-[#173C38] transition hover:bg-[#EAF5F2]"
              >
                Queue
              </Link>
              <Link
                href="/eval"
                className="rounded-lg px-3 py-1.5 text-xs font-semibold text-[#006B60] transition hover:bg-[#EAF5F2]"
              >
                Safety &amp; Eval
              </Link>
            </nav>
            <div className="hidden text-right sm:block">
              <p className="text-sm font-semibold text-[#173C38]">
                {session.name}
              </p>
              <p className="text-xs text-[#536C68]">{session.email}</p>
            </div>
            <button
              type="button"
              onClick={handleLogout}
              className="rounded-lg border border-[#D6E5E1] bg-[#F2F8F6] px-3 py-1.5 text-xs font-semibold text-[#173C38] transition hover:bg-[#EAF5F2]"
            >
              Sign out
            </button>
          </div>
        )}
      </div>
    </header>
  );
}
