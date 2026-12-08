import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "Outpost · Clinician Triage Portal",
  description:
    "Clinician review queue for offline-first Outpost community triage cases.",
};

/**
 * Root layout for the Outpost Clinician Portal.
 */
export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en">
      <body className="min-h-screen bg-white text-[#173C38] antialiased">
        {children}
      </body>
    </html>
  );
}
