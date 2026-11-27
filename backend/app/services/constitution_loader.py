"""Load and validate the Phase 3 constitution JSON dataset.

The loader reads *data/constitution/constitution.json* (relative to the
project root) once at startup, flattens every article into a list of
``Article`` dataclass instances and verifies the expected counts
(6 sections, 27 chapters, 155 articles).

Section 6 articles (154-155) are attached directly to the section without
a chapter — the loader handles this by leaving ``chapter_id`` / ``chapter_title``
as ``None``.
"""

from __future__ import annotations

import json
import logging
from dataclasses import dataclass, field
from pathlib import Path

logger = logging.getLogger(__name__)

# Resolve project root relative to *this* file: backend/app/services/ → project root
_PROJECT_ROOT = Path(__file__).resolve().parents[3]
_DEFAULT_JSON_PATH = _PROJECT_ROOT / "data" / "constitution" / "constitution.json"


@dataclass(frozen=True, slots=True)
class Article:
    """Single Konstitutsiya article with hierarchy metadata."""

    id: str
    number: int
    original_heading: str
    text: str
    section_id: str
    section_number: str
    section_title: str
    chapter_id: str | None
    chapter_number: str | None
    chapter_title: str | None
    source_start_line: int
    source_end_line: int


@dataclass
class ConstitutionData:
    """Container for the full parsed constitution dataset."""

    title: str
    language: str
    articles: list[Article] = field(default_factory=list)
    preamble_text: str = ""

    # Lookup helpers populated by _build_indices
    _by_id: dict[str, Article] = field(default_factory=dict, repr=False)
    _by_number: dict[int, Article] = field(default_factory=dict, repr=False)

    def article_by_id(self, article_id: str) -> Article | None:
        return self._by_id.get(article_id)

    def article_by_number(self, number: int) -> Article | None:
        return self._by_number.get(number)


def load_constitution(path: Path | None = None) -> ConstitutionData:
    """Read the JSON file, flatten articles and validate counts."""
    json_path = path or _DEFAULT_JSON_PATH
    logger.info("Loading constitution data from %s", json_path)

    with open(json_path, encoding="utf-8") as fh:
        raw = json.load(fh)

    doc = raw["document"]
    expected = doc["expected_counts"]

    data = ConstitutionData(
        title=doc["title"],
        language=doc["language"],
        preamble_text=doc.get("preamble", {}).get("text", ""),
    )

    section_count = 0
    chapter_count = 0

    for section in doc["sections"]:
        section_count += 1
        sec_id = section["id"]
        sec_number = section.get("original_number", section.get("number", ""))
        sec_title = section["title"]

        for chapter in section.get("chapters", []):
            chapter_count += 1
            ch_id = chapter["id"]
            ch_number = chapter.get("number", "")
            ch_title = chapter["title"]

            for art in chapter.get("articles", []):
                data.articles.append(
                    Article(
                        id=art["id"],
                        number=art["number"],
                        original_heading=art["original_heading"],
                        text=art["text"],
                        section_id=sec_id,
                        section_number=str(sec_number),
                        section_title=sec_title,
                        chapter_id=ch_id,
                        chapter_number=str(ch_number),
                        chapter_title=ch_title,
                        source_start_line=art["source_start_line"],
                        source_end_line=art["source_end_line"],
                    )
                )

        # Section 6 has articles directly under section (no chapter)
        for art in section.get("articles", []):
            data.articles.append(
                Article(
                    id=art["id"],
                    number=art["number"],
                    original_heading=art["original_heading"],
                    text=art["text"],
                    section_id=sec_id,
                    section_number=str(sec_number),
                    section_title=sec_title,
                    chapter_id=None,
                    chapter_number=None,
                    chapter_title=None,
                    source_start_line=art["source_start_line"],
                    source_end_line=art["source_end_line"],
                )
            )

    # Build lookup indices
    data._by_id = {a.id: a for a in data.articles}
    data._by_number = {a.number: a for a in data.articles}

    # Validate expected counts
    _assert_count("sections", section_count, expected["sections"])
    _assert_count("chapters", chapter_count, expected["chapters"])
    _assert_count("articles", len(data.articles), expected["articles"])

    logger.info(
        "Constitution loaded: %d sections, %d chapters, %d articles",
        section_count,
        chapter_count,
        len(data.articles),
    )
    return data


def _assert_count(label: str, actual: int, expected: int) -> None:
    if actual != expected:
        raise ValueError(
            f"Constitution validation failed: expected {expected} {label}, got {actual}"
        )
