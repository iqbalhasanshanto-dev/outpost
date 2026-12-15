"use client";

import React from "react";
import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { logoutClinician, type ClinicianSession } from "@/lib/api";

interface TopNavProps {
  /** Currently authenticated clinician session, if any. */
  session?: ClinicianSession | null;
}

const NAV_ITEMS = [
  { href: "/", label: "Patient Triage", match: (p: string) => p === "/" },
  {
    href: "/portal",
    label: "Clinician Portal",
    match: (p: string) => p.startsWith("/portal") || p.startsWith("/case"),
  },
  {
    href: "/eval",
    label: "Safety & Eval",
    match: (p: string) => p.startsWith("/eval"),
  },
];

/**
 * Unified top navigation bar for Outpost.
 */
export function TopNav({ session = null }: TopNavProps) {
  const pathname = usePathname() || "/";
  const router = useRouter();

  function handleLogout() {
    logoutClinician();
    router.replace("/login");
  }

  return (
    <header className="sticky top-0 z-30 border-b border-[#D6E5E1] bg-white/95 backdrop-blur">
      <div className="mx-auto flex max-w-6xl flex-wrap items-center justify-between gap-3 px-4 py-3 sm:px-6">
        <Link href="/" className="flex items-center gap-2.5">
          <img
            src="/outpost-icon.png"
            alt="Outpost logo"
            className="h-8 w-8 rounded-lg object-contain"
          />
          <span className="text-lg font-bold tracking-tight text-[#006B60]">
            outpost
          </span>
        </Link>

        <nav className="flex items-center gap-1 rounded-xl border border-[#D6E5E1] bg-[#F4F8F7] p-1">
          {NAV_ITEMS.map((item) => {
            const active = item.match(pathname);
            return (
              <Link
                key={item.href}
                href={item.href}
                className={`rounded-lg px-3 py-1.5 text-xs font-semibold transition ${
                  active
                    ? "bg-[#006B60] text-white"
                    : "text-[#173C38] hover:bg-white"
                }`}
              >
                {item.label}
              </Link>
            );
          })}
        </nav>

        <div className="flex items-center gap-3">
          {session ? (
            <>
              <div className="hidden text-right md:block">
                <p className="text-xs font-semibold text-[#173C38]">
                  {session.name}
                </p>
                <p className="text-[11px] text-[#536C68]">{session.email}</p>
              </div>
              <button
                type="button"
                onClick={handleLogout}
                className="rounded-lg border border-[#D6E5E1] bg-[#F4F8F7] px-2.5 py-1.5 text-xs font-semibold text-[#173C38] transition hover:bg-[#EAF5F2]"
              >
                Sign out
              </button>
            </>
          ) : (
            <Link
              href="/login"
              className="rounded-lg border border-[#D6E5E1] bg-[#F4F8F7] px-3 py-1.5 text-xs font-semibold text-[#006B60] transition hover:bg-[#EAF5F2]"
            >
              Clinician Login
            </Link>
          )}
        </div>
      </div>
    </header>
  );
}
