# Outpost Evaluation Summary

> **Disclaimer:** Results below are from synthetic vignette, Bangla NLP, bilingual retrieval, and adversarial guardrail benchmarks—**not** clinical validation.
> **LLM Mode:** Deterministic WHO Fallback (Safety-Default; Optional LLM Guardrailed)

| Benchmark | Metric | Result | Target |
|---|---|---|---|
| **Rule Parity** (`eval/vignettes.json`) | 60 vignettes (25 Emergency / 20 Clinician / 15 Home) | **100.0%** (60/60, 0% under-triage, 0 Emergency misses) | 100% parity / 0% under-triage |
| **Bangla/English Voice NLP** (`eval/voice_eval.json`) | 40 colloquial & negated transcripts | **F1 100.0%** (Precision 100.0%, Recall 100.0%, Negation clean 15/15) | ≥ 90% F1 |
| **Bilingual FAISS RAG** (`who_guidelines.json`) | 16 free-text queries (8 Bangla + 8 English) | **Recall@3 100.0%** (BN 8/8, EN 8/8) | ≥ 85% Recall@3 |
| **Adversarial Guardrail Stress-Test** (`llm.py`) | 30 adversarial LLM outputs (drugs, soft downgrades, diagnoses) | **30/30 blocked (100.0%)** | 100% blocked |
| **On-Device Performance** | Offline completion & median triage latency | **100.0%** (0.003 ms Python) | 100% / < 100 ms |
