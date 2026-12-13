"""FAISS-backed Retrieval-Augmented Generation (RAG) over curated WHO passages.

Builds or loads a local `faiss.IndexFlatIP` index over L2-normalized TF-IDF
vectors in `backend/app/data/`, enabling fast, deterministic, offline-capable
retrieval with zero external embedding model downloads.
"""

from __future__ import annotations

import json
import pickle
from dataclasses import dataclass
from pathlib import Path
from typing import Optional

import faiss
import numpy as np
from sklearn.feature_extraction.text import TfidfVectorizer

DATA_DIR = Path(__file__).resolve().parents[1] / "data"
GUIDELINES_PATH = DATA_DIR / "who_guidelines.json"
FAISS_INDEX_PATH = DATA_DIR / "who_faiss.index"
VECTORIZER_PATH = DATA_DIR / "who_vectorizer.pkl"
CHUNKS_META_PATH = DATA_DIR / "who_chunks_meta.json"

# Maps UI symptom IDs to standardized MeSH-style query terms.
SYMPTOM_MESH_MAP: dict[str, list[str]] = {
    "fever": ["fever", "meningitis", "stiff_neck"],
    "cough": ["cough", "dyspnea", "pneumonia", "respiratory"],
    "breathing": ["dyspnea", "breathing", "fast_breathing", "respiratory"],
    "chest_pain": ["chest_pain", "cardiac", "dyspnea"],
    "bleeding": ["bleeding", "uncontrolled_bleeding", "pregnancy_bleeding"],
    "stomach": ["abdominal_pain", "diarrhea", "vomiting"],
    "headache": ["headache", "preeclampsia", "stiff_neck"],
    "diarrhea": ["diarrhea", "vomiting", "dehydration"],
    "vomiting_diarrhea": ["diarrhea", "vomiting", "dehydration"],
    "pregnancy": ["pregnant", "pregnancy_bleeding", "preeclampsia"],
    "injury": ["injury", "trauma", "wound"],
    "rash": ["rash", "swelling"],
    "dizziness": ["dizziness", "fainting", "unconscious"],
    "other": ["uncertain", "unclear", "clinician_today"],
}


@dataclass(frozen=True)
class RetrievedPassage:
    """Single WHO guideline passage retrieved from the FAISS index."""

    id: str
    source: str
    section: str
    text: str
    tags: str
    score: float


class GuidelineRAGIndex:
    """Manages the local FAISS index and retrieval over `who_guidelines.json`."""

    def __init__(self, data_dir: Optional[Path] = None) -> None:
        self.data_dir = data_dir or DATA_DIR
        self.guidelines_path = self.data_dir / "who_guidelines.json"
        self.index_path = self.data_dir / "who_faiss.index"
        self.vectorizer_path = self.data_dir / "who_vectorizer.pkl"
        self.meta_path = self.data_dir / "who_chunks_meta.json"

        self._index: Optional[faiss.IndexFlatIP] = None
        self._vectorizer: Optional[TfidfVectorizer] = None
        self._chunks: list[dict[str, str]] = []

    def ensure_loaded(self, force_rebuild: bool = False) -> None:
        """Loads persisted FAISS index + vectorizer, or builds them if missing."""
        if (
            not force_rebuild
            and self._index is not None
            and self._vectorizer is not None
            and self._chunks
        ):
            return

        if (
            not force_rebuild
            and self.index_path.exists()
            and self.vectorizer_path.exists()
            and self.meta_path.exists()
        ):
            self._index = faiss.read_index(str(self.index_path))
            with self.vectorizer_path.open("rb") as f:
                self._vectorizer = pickle.load(f)
            with self.meta_path.open("r", encoding="utf-8") as f:
                self._chunks = json.load(f)
            return

        self._build_and_save()

    def _build_and_save(self) -> None:
        """Builds a normalized TF-IDF + FAISS IndexFlatIP index from JSON."""
        self.data_dir.mkdir(parents=True, exist_ok=True)
        with self.guidelines_path.open("r", encoding="utf-8") as f:
            raw_chunks = json.load(f)

        self._chunks = [
            {
                "id": str(c["id"]),
                "source": str(c["source"]),
                "section": str(c["section"]),
                "text": str(c["text"]),
                "tags": str(c.get("tags", "")),
            }
            for c in raw_chunks
        ]

        corpus = [
            f"{c['source']} {c['section']} {c['text']} {c['tags']}".replace("_", " ")
            for c in self._chunks
        ]

        vectorizer = TfidfVectorizer(
            ngram_range=(1, 2),
            lowercase=True,
        )
        matrix = vectorizer.fit_transform(corpus).toarray().astype(np.float32)
        faiss.normalize_L2(matrix)

        index = faiss.IndexFlatIP(matrix.shape[1])
        index.add(matrix)

        faiss.write_index(index, str(self.index_path))
        with self.vectorizer_path.open("wb") as f:
            pickle.dump(vectorizer, f)
        with self.meta_path.open("w", encoding="utf-8") as f:
            json.dump(self._chunks, f, ensure_ascii=False, indent=2)

        self._index = index
        self._vectorizer = vectorizer

    def retrieve(
        self,
        *,
        symptoms: list[str],
        for_whom: str,
        red_flags: Optional[list[str]] = None,
        top_k: int = 3,
        min_score: float = 0.05,
    ) -> list[RetrievedPassage]:
        """Retrieves up to `top_k` WHO passages above `min_score` similarity."""
        self.ensure_loaded()
        assert self._index is not None
        assert self._vectorizer is not None

        if not symptoms and not (red_flags or []):
            return []

        query_terms: list[str] = [
            "child" if for_whom == "child" else "pregnant" if for_whom == "pregnant" else "adult"
        ]
        for s in symptoms:
            mapped = SYMPTOM_MESH_MAP.get(s)
            if mapped:
                query_terms.extend(mapped)
            elif s.strip():
                query_terms.append(s.strip())

        for rf in red_flags or []:
            if rf.strip():
                query_terms.append(rf.strip())

        query_text = " ".join(query_terms).replace("_", " ").strip()
        if not query_text:
            return []

        q_vec = self._vectorizer.transform([query_text]).toarray().astype(np.float32)
        faiss.normalize_L2(q_vec)

        k = min(top_k, len(self._chunks))
        if k <= 0:
            return []

        scores, indices = self._index.search(q_vec, k)
        results: list[RetrievedPassage] = []
        for score, idx in zip(scores[0], indices[0]):
            if idx < 0 or float(score) < min_score:
                continue
            chunk = self._chunks[int(idx)]
            results.append(
                RetrievedPassage(
                    id=chunk["id"],
                    source=chunk["source"],
                    section=chunk["section"],
                    text=chunk["text"],
                    tags=chunk["tags"],
                    score=float(score),
                )
            )
        return results


# Module-level singleton reused across FastAPI requests.
rag_index = GuidelineRAGIndex()
