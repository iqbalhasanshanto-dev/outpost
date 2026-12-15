import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "Outpost — Offline WHO Clinical Triage & Clinician Portal",
  description:
    "Offline-first Bangla and English WHO clinical triage, local health facility routing, and clinician review portal.",
};

/**
 * Root layout for Outpost.
 */
export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en">
      <body className="min-h-screen bg-[#F4F8F7] text-[#173C38] antialiased">
        {children}
      </body>
    </html>
  );
}
