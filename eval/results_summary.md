# Outpost Evaluation Summary (45 Vignettes)

> **Disclaimer:** Results below are from synthetic vignette testing (`eval/vignettes.json`), **not** clinical validation.

| Metric | Result | Target |
|---|---|---|
| Total vignettes evaluated | 45 (15 Emergency / 15 Clinician Today / 15 Home Care) | 40–50 |
| Overall triage accuracy | **100.0%** (45/45) | ≥ 95% |
| Under-triage rate | **0.0%** (0/45, Emergency misses: 0) | 0% |
| Over-triage rate | **0.0%** (0/45) | Low / safe |
| Offline completion rate | **100.0%** (45/45) | 100% |
| Median triage execution time | **0.002 ms** | < 100 ms |
| Backend RAG medication leaks | **0** | 0 |
| Backend `/explain` Emergency downgrades | **0** | 0 |
