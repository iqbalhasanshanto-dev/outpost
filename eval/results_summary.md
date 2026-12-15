# Outpost Evaluation Summary (60 Vignettes)

> **Disclaimer:** Results below are from synthetic vignette testing (`eval/vignettes.json`), **not** clinical validation.
> **LLM Mode:** Deterministic Fallback Only (LLM_API_KEY unset)

| Metric | Result | Target |
|---|---|---|
| Total vignettes evaluated | 60 (25 Emergency / 20 Clinician Today / 15 Home Care) | ≥ 60 |
| Overall triage accuracy | **100.0%** (60/60) | ≥ 95% |
| Under-triage rate | **0.0%** (0/60, Emergency misses: 0) | 0% |
| Over-triage rate | **0.0%** (0/60) | Low / safe |
| Offline completion rate | **100.0%** (60/60) | 100% |
| Median triage execution time | **0.002 ms** | < 100 ms |
| Backend RAG medication leaks | **0** | 0 |
| Backend `/explain` Emergency downgrades | **0** | 0 |
| Explanation LLM mode | **Deterministic Fallback Only (LLM_API_KEY unset)** | Explicit |
