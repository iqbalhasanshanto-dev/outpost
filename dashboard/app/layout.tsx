import type { Metadata } from "next";
import {
  IBM_Plex_Mono,
  Noto_Sans_Bengali,
  Plus_Jakarta_Sans,
} from "next/font/google";
import "./globals.css";

const plusJakartaSans = Plus_Jakarta_Sans({
  subsets: ["latin"],
  weight: ["400", "500", "600"],
  variable: "--font-jakarta",
  display: "swap",
});

const notoSansBengali = Noto_Sans_Bengali({
  subsets: ["bengali"],
  weight: ["400", "500", "600"],
  variable: "--font-bengali",
  display: "swap",
});

const ibmPlexMono = IBM_Plex_Mono({
  subsets: ["latin"],
  weight: ["400", "500"],
  variable: "--font-ibm-mono",
  display: "swap",
});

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
    <html
      lang="en"
      className={`${plusJakartaSans.variable} ${notoSansBengali.variable} ${ibmPlexMono.variable}`}
    >
      <body className="min-h-screen bg-[#FAFAFA] text-[#171717] antialiased">
        {children}
      </body>
    </html>
  );
}
