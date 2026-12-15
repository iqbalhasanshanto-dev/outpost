"""Bilingual (English + Bangla) FAISS-backed WHO guideline retrieval service.

Builds an in-memory `faiss.IndexFlatIP` hybrid vector index over BOTH English
(`source`, `section`, `text`, `tags`) and Bangla (`text_bn`) WHO guideline
passages using:
1. Word n-gram TF-IDF vectors `(1, 2)` for exact medical & bilingual terms.
2. Subword character n-gram vectors `char_wb (3, 5)` to capture Bangla
   morphological inflections (e.g., জ্বর/জ্বরের/জ্বরে, শ্বাসকষ্ট/শ্বাসকষ্টে)
   and English spelling variants with zero external model downloads.

Both channels are L2-normalized and concatenated before indexing in FAISS,
enabling fast (<10ms), deterministic, 100% offline-capable bilingual retrieval.
"""

from __future__ import annotations

import json
from dataclasses import dataclass
from pathlib import Path
from typing import Optional

import faiss
import numpy as np
from sklearn.feature_extraction.text import TfidfVectorizer

DATA_DIR = Path(__file__).resolve().parents[1] / "data"
GUIDELINES_PATH = DATA_DIR / "who_guidelines.json"

# Maps UI symptom IDs to standardized bilingual MeSH-style query terms.
SYMPTOM_MESH_MAP: dict[str, list[str]] = {
    "fever": ["fever", "meningitis", "stiff_neck", "জ্বর"],
    "cough": ["cough", "dyspnea", "pneumonia", "respiratory", "কাশি"],
    "breathing": ["dyspnea", "breathing", "fast_breathing", "respiratory", "শ্বাসকষ্ট"],
    "chest_pain": ["chest_pain", "cardiac", "dyspnea", "বুকে ব্যথা"],
    "bleeding": ["bleeding", "uncontrolled_bleeding", "pregnancy_bleeding", "রক্তক্ষরণ"],
    "stomach": ["abdominal_pain", "diarrhea", "vomiting", "পেটে ব্যথা"],
    "headache": ["headache", "preeclampsia", "stiff_neck", "মাথাব্যথা"],
    "diarrhea": ["diarrhea", "vomiting", "dehydration", "ডায়রিয়া", "পাতলা পায়খানা"],
    "vomiting_diarrhea": ["diarrhea", "vomiting", "dehydration", "বমি", "ডায়রিয়া"],
    "pregnancy": ["pregnant", "pregnancy_bleeding", "preeclampsia", "গর্ভাবস্থা"],
    "injury": ["injury", "trauma", "wound", "আঘাত"],
    "rash": ["rash", "swelling", "anaphylaxis", "ফুসকুড়ি"],
    "dizziness": ["dizziness", "fainting", "unconscious", "মাথা ঘোরা"],
    "other": ["uncertain", "unclear", "clinician_today", "অনিশ্চিত"],
}


@dataclass(frozen=True)
class RetrievedPassage:
    """Single WHO guideline passage retrieved from the bilingual FAISS index."""

    id: str
    source: str
    section: str
    text: str
    tags: str
    score: float
    text_bn: str = ""


class GuidelineRAGIndex:
    """Manages the in-memory bilingual FAISS index over `who_guidelines.json`."""

    def __init__(self, data_dir: Optional[Path] = None) -> None:
        self.data_dir = data_dir or DATA_DIR
        self.guidelines_path = self.data_dir / "who_guidelines.json"

        self._index: Optional[faiss.IndexFlatIP] = None
        self._word_vectorizer: Optional[TfidfVectorizer] = None
        self._char_vectorizer: Optional[TfidfVectorizer] = None
        self._chunks: list[dict[str, str]] = []

    def ensure_loaded(self, force_rebuild: bool = False) -> None:
        """Builds the in-memory bilingual word+subword FAISS index."""
        if (
            not force_rebuild
            and self._index is not None
            and self._word_vectorizer is not None
            and self._char_vectorizer is not None
            and self._chunks
        ):
            return

        self._build_in_memory()

    def _encode_texts(self, texts: list[str], *, fit: bool = False) -> np.ndarray:
        """Encodes bilingual English+Bangla texts into L2-normalized hybrid vectors."""
        if fit:
            word_vec = TfidfVectorizer(
                ngram_range=(1, 2),
                lowercase=True,
                token_pattern=r"(?u)\b\w+\b",
                sublinear_tf=True,
            )
            char_vec = TfidfVectorizer(
                analyzer="char_wb",
                ngram_range=(3, 5),
                lowercase=True,
                sublinear_tf=True,
            )
            w_mat = word_vec.fit_transform(texts).toarray().astype(np.float32)
            c_mat = char_vec.fit_transform(texts).toarray().astype(np.float32)
            self._word_vectorizer = word_vec
            self._char_vectorizer = char_vec
        else:
            assert self._word_vectorizer is not None
            assert self._char_vectorizer is not None
            w_mat = self._word_vectorizer.transform(texts).toarray().astype(np.float32)
            c_mat = self._char_vectorizer.transform(texts).toarray().astype(np.float32)

        faiss.normalize_L2(w_mat)
        faiss.normalize_L2(c_mat)

        # Weight word channel (0.65) + Bangla/English subword channel (0.35)
        combined = np.hstack([w_mat * 0.65, c_mat * 0.35]).astype(np.float32)
        faiss.normalize_L2(combined)
        return combined

    def _build_in_memory(self) -> None:
        """Builds a bilingual L2-normalized FAISS IndexFlatIP index in memory."""
        with self.guidelines_path.open("r", encoding="utf-8") as f:
            raw_chunks = json.load(f)

        self._chunks = [
            {
                "id": str(c["id"]),
                "source": str(c["source"]),
                "section": str(c["section"]),
                "text": str(c["text"]),
                "text_bn": str(c.get("text_bn", "")),
                "tags": str(c.get("tags", "")),
            }
            for c in raw_chunks
        ]

        corpus = [
            f"{c['source']} {c['section']} {c['text']} {c['text_bn']} {c['tags']}".replace(
                "_", " "
            )
            for c in self._chunks
        ]

        matrix = self._encode_texts(corpus, fit=True)
        index = faiss.IndexFlatIP(matrix.shape[1])
        index.add(matrix)
        self._index = index

    def retrieve(
        self,
        *,
        symptoms: list[str],
        for_whom: str,
        red_flags: Optional[list[str]] = None,
        query_text: Optional[str] = None,
        top_k: int = 3,
        min_score: float = 0.05,
    ) -> list[RetrievedPassage]:
        """Retrieves up to `top_k` WHO passages above `min_score` similarity.

        Supports structured `symptoms`/`red_flags` as well as free-text
        Bangla or English `query_text`.
        """
        self.ensure_loaded()
        assert self._index is not None

        has_free_text = bool(query_text and query_text.strip())
        if not symptoms and not (red_flags or []) and not has_free_text:
            return []

        query_terms: list[str] = []
        if for_whom == "child":
            query_terms.extend(["child", "শিশু"])
        elif for_whom == "pregnant":
            query_terms.extend(["pregnant", "গর্ভবতী", "গর্ভাবস্থা"])
        elif for_whom == "myself":
            query_terms.append("adult")

        for s in symptoms:
            mapped = SYMPTOM_MESH_MAP.get(s)
            if mapped:
                query_terms.extend(mapped)
            elif s.strip():
                query_terms.append(s.strip())

        for rf in red_flags or []:
            if rf.strip():
                query_terms.append(rf.strip())

        if has_free_text:
            query_terms.append(query_text.strip())  # type: ignore[union-attr]

        full_query = " ".join(query_terms).replace("_", " ").strip()
        if not full_query:
            return []

        q_vec = self._encode_texts([full_query], fit=False)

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
                    text_bn=chunk.get("text_bn", ""),
                    tags=chunk["tags"],
                    score=float(score),
                )
            )
        return results


# Module-level singleton reused across FastAPI requests.
rag_index = GuidelineRAGIndex()
