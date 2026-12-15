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
  { href: "/", label: "Patient triage", match: (p: string) => p === "/" },
  {
    href: "/portal",
    label: "Clinician portal",
    match: (p: string) => p.startsWith("/portal") || p.startsWith("/case"),
  },
  {
    href: "/eval",
    label: "Safety evaluation",
    match: (p: string) => p.startsWith("/eval"),
  },
];

/**
 * Quiet top navigation bar for Outpost.
 */
export function TopNav({ session = null }: TopNavProps) {
  const pathname = usePathname() || "/";
  const router = useRouter();

  function handleLogout() {
    logoutClinician();
    router.replace("/login");
  }

  return (
    <header className="sticky top-0 z-30 border-b border-[#E5E5E5] bg-white/95 backdrop-blur-sm">
      <div className="mx-auto flex h-14 max-w-6xl items-center justify-between gap-4 px-4 sm:px-6">
        <Link href="/" className="flex items-center gap-2">
          <img
            src="/outpost-icon.png"
            alt="Outpost"
            className="h-7 w-7 rounded-md object-contain"
          />
          <span className="text-base font-semibold tracking-tight text-[#171717]">
            outpost
          </span>
        </Link>

        <nav className="flex items-center gap-1 rounded-[10px] border border-[#E5E5E5] bg-[#F4F4F5] p-1">
          {NAV_ITEMS.map((item) => {
            const active = item.match(pathname);
            return (
              <Link
                key={item.href}
                href={item.href}
                className={`rounded-md px-3 py-1 text-xs font-medium transition-colors duration-150 ${
                  active
                    ? "bg-white text-[#171717] shadow-[0_1px_2px_rgba(0,0,0,0.06)]"
                    : "text-[#525252] hover:text-[#171717]"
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
                <p className="text-xs font-medium text-[#171717]">
                  {session.name}
                </p>
                <p className="text-xs text-[#737373]">{session.email}</p>
              </div>
              <button
                type="button"
                onClick={handleLogout}
                className="text-xs font-medium text-[#525252] transition-colors duration-150 hover:text-[#171717]"
              >
                Sign out
              </button>
            </>
          ) : (
            <Link
              href="/login"
              className="text-xs font-medium text-[#525252] transition-colors duration-150 hover:text-[#171717]"
            >
              Clinician login
            </Link>
          )}
        </div>
      </div>
    </header>
  );
}
