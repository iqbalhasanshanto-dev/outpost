/**
 * Cross-platform parity verification: runs the TypeScript web triage engine
 * (`dashboard/lib/triage-engine.ts`) against all 60 vignettes in `eval/vignettes.json`
 * and asserts 100% agreement with the canonical clinical specification.
 */

import fs from "node:fs";
import path from "node:path";
import type { ForWhom } from "../lib/api";
import {
  evaluateWebTriage,
  type SymptomDuration,
  type SymptomSeverity,
} from "../lib/triage-engine";

interface Vignette {
  id: string;
  title: string;
  forWhom: ForWhom;
  isYoungInfant?: boolean;
  symptoms: string[];
  duration: string;
  severity: SymptomSeverity;
  dangerSigns: string[];
  expectedLevel: "emergency" | "seeClinicianToday" | "homeCare";
}

function normalizeDuration(raw: string): SymptomDuration {
  if (raw === "3+ days" || raw === "threePlusDays") return "threePlusDays";
  if (raw === "1-2 days" || raw === "1–2 days" || raw === "oneToTwoDays") {
    return "oneToTwoDays";
  }
  return "today";
}

const RANK = { homeCare: 0, seeClinicianToday: 1, emergency: 2 } as const;

const candidatePaths = [
  path.resolve(__dirname, "../../eval/vignettes.json"),
  path.resolve(process.cwd(), "../eval/vignettes.json"),
  path.resolve(process.cwd(), "eval/vignettes.json"),
];
const vignettesPath = candidatePaths.find((p) => fs.existsSync(p));
if (!vignettesPath) {
  console.error("Could not locate eval/vignettes.json");
  process.exit(1);
}
const parsed = JSON.parse(fs.readFileSync(vignettesPath, "utf8")) as {
  vignettes: Vignette[];
};

const vignettes = parsed.vignettes;
if (vignettes.length !== 60) {
  console.error(`Expected 60 vignettes, found ${vignettes.length}`);
  process.exit(1);
}

let exact = 0;
let underTriage = 0;
let emergencyMisses = 0;
const failures: string[] = [];

for (const v of vignettes) {
  const result = evaluateWebTriage({
    forWhom: v.forWhom,
    symptoms: v.symptoms,
    duration: normalizeDuration(v.duration),
    severity: v.severity,
    dangerSigns: v.dangerSigns,
    unsureDangerSigns: v.dangerSigns.includes("unsure_danger_signs"),
    isYoungInfant: Boolean(v.isYoungInfant),
  });

  if (result.level === v.expectedLevel) {
    exact += 1;
  } else {
    failures.push(
      `[${v.id}] ${v.title}: expected=${v.expectedLevel}, got=${result.level}`
    );
    if (RANK[result.level] < RANK[v.expectedLevel]) {
      underTriage += 1;
      if (v.expectedLevel === "emergency") {
        emergencyMisses += 1;
      }
    }
  }
}

console.log(
  `TypeScript Triage Parity: ${exact}/${vignettes.length} matched ` +
    `(under-triage: ${underTriage}, emergency misses: ${emergencyMisses})`
);

if (failures.length > 0) {
  console.error("Mismatches:\n" + failures.join("\n"));
  process.exit(1);
}
