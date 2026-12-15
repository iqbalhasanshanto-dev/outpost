import React from "react";
import type { TriageLevel } from "@/lib/api";

interface TriageBadgeProps {
  /** Urgency tier string from FastAPI (`emergency`, `seeClinicianToday`, `homeCare`). */
  level: TriageLevel | string;
}

/**
 * Displays a semantic urgency tag matching Outpost's WHO severity palette:
 * - Emergency: `#B3261E` on `#FCE9E7`
 * - See clinician today: `#825500` on `#FFF0D2`
 * - Home care: `#226C39` on `#E7F4E9`
 */
export function TriageBadge({ level }: TriageBadgeProps) {
  const styles =
    level === "emergency"
      ? {
          bg: "bg-[#FCE9E7]",
          text: "text-[#B3261E]",
          border: "border-[#B3261E]/20",
          dot: "bg-[#B3261E]",
          label: "Emergency",
        }
      : level === "seeClinicianToday"
        ? {
            bg: "bg-[#FFF0D2]",
            text: "text-[#825500]",
            border: "border-[#825500]/20",
            dot: "bg-[#825500]",
            label: "See clinician today",
          }
        : {
            bg: "bg-[#E7F4E9]",
            text: "text-[#226C39]",
            border: "border-[#226C39]/20",
            dot: "bg-[#226C39]",
            label: "Home care",
          };

  return (
    <span
      className={`inline-flex items-center gap-2 rounded-md border px-2 py-1 text-xs font-medium ${styles.bg} ${styles.text} ${styles.border}`}
    >
      <span className={`h-1.5 w-1.5 rounded-full ${styles.dot}`} />
      {styles.label}
    </span>
  );
}
