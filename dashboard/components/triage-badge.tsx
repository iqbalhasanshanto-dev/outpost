import React from "react";
import type { TriageLevel } from "@/lib/api";

interface TriageBadgeProps {
  /** Urgency tier string from FastAPI (`emergency`, `seeClinicianToday`, `homeCare`). */
  level: TriageLevel | string;
}

/**
 * Displays a color-coded urgency pill matching Outpost's mobile palette:
 * - Emergency: `#B3261E` on `#FCE9E7`
 * - See Clinician Today: `#825500` on `#FFF0D2`
 * - Home Care: `#226C39` on `#E7F4E9`
 */
export function TriageBadge({ level }: TriageBadgeProps) {
  const styles =
    level === "emergency"
      ? {
          bg: "bg-[#FCE9E7]",
          text: "text-[#B3261E]",
          border: "border-[#B3261E]/25",
          dot: "bg-[#B3261E]",
          label: "Emergency",
        }
      : level === "seeClinicianToday"
        ? {
            bg: "bg-[#FFF0D2]",
            text: "text-[#825500]",
            border: "border-[#825500]/25",
            dot: "bg-[#825500]",
            label: "See Clinician Today",
          }
        : {
            bg: "bg-[#E7F4E9]",
            text: "text-[#226C39]",
            border: "border-[#226C39]/25",
            dot: "bg-[#226C39]",
            label: "Home Care",
          };

  return (
    <span
      className={`inline-flex items-center gap-1.5 rounded-full border px-2.5 py-1 text-xs font-semibold ${styles.bg} ${styles.text} ${styles.border}`}
    >
      <span className={`h-2 w-2 rounded-full ${styles.dot}`} />
      {styles.label}
    </span>
  );
}
