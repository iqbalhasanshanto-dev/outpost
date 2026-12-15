import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "Outpost (আউটপোস্ট) · Offline-First Clinical Triage & Clinician Portal",
  description:
    "Live interactive web demo of Outpost: offline-first Bangla & English WHO clinical triage app, local facility finder, and clinician review portal.",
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
