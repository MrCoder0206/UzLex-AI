"""Parse lex.txt into a deterministic, source-linked Constitution dataset."""

from __future__ import annotations

import argparse
from collections import Counter
import hashlib
import json
import os
from pathlib import Path
import re
import stat
import sys
import tempfile
from typing import Any


ROOT = Path(__file__).resolve().parents[1]
DEFAULT_SOURCE = ROOT / "lex.txt"
DEFAULT_OUTPUT = ROOT / "data/constitution/constitution.json"
DEFAULT_SCHEMA = ROOT / "data/constitution/schema.json"
DEFAULT_REPORT = ROOT / "data/constitution/validation-report.json"
EXPECTED_COUNTS = {"sections": 6, "chapters": 27, "articles": 155}
SCHEMA_VERSION = "1.0"

SECTION_ORDINALS = {
    "BIRINCHI": 1,
    "IKKINCHI": 2,
    "UCHINCHI": 3,
    "TOʻRTINCHI": 4,
    "BESHINCHI": 5,
    "OLTINCHI": 6,
}

SECTION_RE = re.compile(r"^([A-Zʻʼ‘’']+) BOʻLIM\. (.+)$")
CHAPTER_RE = re.compile(r"^([IVXLCDM]+) bob\. (.+)$", re.IGNORECASE)
ARTICLE_RE = re.compile(r"^(\d+)-modda\.$")
SEPARATOR_RE = re.compile(r"-{5,}")
MALFORMED_ARTICLE_RE = re.compile(r"^\s*\d+\s*-\s*modda\b", re.IGNORECASE)
SPECIAL_CLAUSE_RE = re.compile(r"\b\d+¹\)")


class ParseError(ValueError):
    """Raised when the source contains an unrecognized structural heading."""


def _decode_lines(source_bytes: bytes) -> tuple[str, list[str]]:
    try:
        source_text = source_bytes.decode("utf-8")
    except UnicodeDecodeError as error:
        raise ParseError(f"Source is not valid UTF-8: {error}") from error

    # Split only on the file's line-feed character; splitlines() would also
    # treat Unicode line/paragraph separators inside legal text as boundaries.
    lines = source_text.split("\n")
    if lines and lines[-1] == "" and source_text.endswith("\n"):
        lines.pop()
    # CRLF is a line-ending convention, not part of a source paragraph.
    lines = [line[:-1] if line.endswith("\r") else line for line in lines]
    return source_text, lines


def _roman_to_int(numeral: str) -> int:
    values = {"I": 1, "V": 5, "X": 10, "L": 50, "C": 100, "D": 500, "M": 1000}
    total = 0
    previous = 0
    for character in reversed(numeral.upper()):
        value = values[character]
        if value < previous:
            total -= value
        else:
            total += value
            previous = value
    if total <= 0 or _int_to_roman(total) != numeral.upper():
        raise ParseError(f"Invalid Roman numeral in chapter heading: {numeral!r}")
    return total


def _int_to_roman(number: int) -> str:
    parts = (
        (1000, "M"),
        (900, "CM"),
        (500, "D"),
        (400, "CD"),
        (100, "C"),
        (90, "XC"),
        (50, "L"),
        (40, "XL"),
        (10, "X"),
        (9, "IX"),
        (5, "V"),
        (4, "IV"),
        (1, "I"),
    )
    result: list[str] = []
    for value, symbol in parts:
        count, number = divmod(number, value)
        result.append(symbol * count)
    return "".join(result)


def parse_source_bytes(
    source_bytes: bytes,
    *,
    source_file: str = "lex.txt",
    expected_counts: dict[str, int] | None = None,
) -> tuple[dict[str, Any], dict[str, Any]]:
    """Parse UTF-8 source bytes without normalizing legal text.

    The returned audit metadata is separate from the canonical dataset. The
    source checksum always covers the exact input bytes.
    """
    source_text, lines = _decode_lines(source_bytes)
    if len(lines) < 4 or not lines[0]:
        raise ParseError("Source must begin with a title, adoption information and preamble.")

    try:
        preamble_index = lines.index("MUQADDIMA", 1)
    except ValueError as error:
        raise ParseError("The source preamble heading 'MUQADDIMA' was not found.") from error
    if preamble_index == 1:
        raise ParseError("Introductory/adoption information is missing before MUQADDIMA.")

    expected = dict(expected_counts or EXPECTED_COUNTS)
    source_hash = hashlib.sha256(source_bytes).hexdigest()
    intro_lines = lines[1:preamble_index]
    document: dict[str, Any] = {
        "schema_version": SCHEMA_VERSION,
        "document": {
            "title": lines[0],
            "language": "uz-Latn",
            "source_file": Path(source_file).name,
            "source_sha256": source_hash,
            "source_encoding": "UTF-8",
            "source_byte_count": len(source_bytes),
            "source_line_count": len(lines),
            "source_character_count": len(source_text),
            "introductory_information": "\n".join(intro_lines),
            "introductory_information_source_start_line": 2,
            "introductory_information_source_end_line": preamble_index,
            "expected_counts": expected,
            "preamble": {
                "original_heading": "MUQADDIMA",
                "text": "",
                "source_start_line": preamble_index + 1,
                "source_end_line": preamble_index,
            },
            "sections": [],
        },
    }

    current_section: dict[str, Any] | None = None
    current_chapter: dict[str, Any] | None = None
    current_body: dict[str, Any] | None = document["document"]["preamble"]
    current_body_lines: list[str] = []
    separators: list[int] = []
    blank_lines_outside_content: list[int] = []
    structural_warnings: list[str] = []

    def close_body(end_line: int) -> None:
        nonlocal current_body, current_body_lines
        if current_body is None:
            return
        current_body["text"] = "\n".join(current_body_lines)
        current_body["source_end_line"] = max(
            current_body["source_start_line"], end_line
        )
        current_body = None
        current_body_lines = []

    def close_chapter(end_line: int) -> None:
        nonlocal current_chapter
        if current_chapter is not None:
            current_chapter["source_end_line"] = max(
                current_chapter["source_start_line"], end_line
            )
            current_chapter = None

    def close_section(end_line: int) -> None:
        nonlocal current_section
        if current_section is not None:
            current_section["source_end_line"] = max(
                current_section["source_start_line"], end_line
            )
            current_section = None

    for line_number, line in enumerate(lines[preamble_index + 1 :], preamble_index + 2):
        if line == "MUQADDIMA":
            raise ParseError(f"Duplicate preamble heading at source line {line_number}.")

        if SEPARATOR_RE.fullmatch(line):
            if current_body is None:
                structural_warnings.append(
                    f"Separator at source line {line_number} is not attached to a preamble/article body."
                )
            else:
                close_body(line_number - 1)
            separators.append(line_number)
            continue

        section_match = SECTION_RE.fullmatch(line)
        chapter_match = CHAPTER_RE.fullmatch(line)
        article_match = ARTICLE_RE.fullmatch(line)

        if section_match:
            close_body(line_number - 1)
            close_chapter(line_number - 1)
            close_section(line_number - 1)
            original_number, title = section_match.groups()
            try:
                section_number = SECTION_ORDINALS[original_number]
            except KeyError as error:
                raise ParseError(
                    f"Unknown section ordinal {original_number!r} at source line {line_number}."
                ) from error
            current_section = {
                "id": f"section-{section_number:02d}",
                "number": section_number,
                "original_number": original_number,
                "title": title,
                "original_heading": line,
                "source_start_line": line_number,
                "source_end_line": line_number,
                "chapters": [],
                "articles": [],
            }
            document["document"]["sections"].append(current_section)
            continue

        if chapter_match:
            if current_section is None:
                raise ParseError(f"Chapter appears before a section at line {line_number}.")
            close_body(line_number - 1)
            close_chapter(line_number - 1)
            original_number, title = chapter_match.groups()
            _roman_to_int(original_number)
            current_chapter = {
                "id": f"chapter-{sum(len(s['chapters']) for s in document['document']['sections']) + 1:02d}",
                "number": original_number,
                "title": title,
                "original_heading": line,
                "section_id": current_section["id"],
                "source_start_line": line_number,
                "source_end_line": line_number,
                "articles": [],
            }
            current_section["chapters"].append(current_chapter)
            continue

        if article_match:
            if current_section is None:
                raise ParseError(f"Article appears before a section at line {line_number}.")
            close_body(line_number - 1)
            article_number = int(article_match.group(1))
            article: dict[str, Any] = {
                "id": f"article-{article_number:03d}",
                "number": article_number,
                "original_heading": line,
                "text": "",
                "section_id": current_section["id"],
                "chapter_id": current_chapter["id"] if current_chapter else None,
                "source_start_line": line_number,
                "source_end_line": line_number,
            }
            if current_chapter is None:
                current_section["articles"].append(article)
            else:
                current_chapter["articles"].append(article)
            current_body = article
            current_body_lines = []
            continue

        if (
            MALFORMED_ARTICLE_RE.match(line)
            or re.match(r"^\s*\S+\s+BO[ʻʼ‘’']LIM\b", line, re.IGNORECASE)
            or re.match(r"^\s*[IVXLCDM]+\s+bob\b", line, re.IGNORECASE)
        ):
            raise ParseError(f"Malformed structural heading at source line {line_number}: {line!r}")

        if current_body is None:
            if not line:
                blank_lines_outside_content.append(line_number)
                continue
            raise ParseError(
                f"Unexpected text outside a preamble/article at source line {line_number}: {line!r}"
            )
        current_body_lines.append(line)

    close_body(len(lines))
    close_chapter(len(lines))
    close_section(len(lines))

    if not document["document"]["preamble"]["text"].strip():
        raise ParseError("Preamble text is empty or missing.")
    if not document["document"]["sections"]:
        raise ParseError("No Constitution sections were parsed.")

    special_clauses: list[dict[str, Any]] = []
    for article in iter_articles(document):
        for text_line_offset, text_line in enumerate(article["text"].split("\n"), 1):
            for match in SPECIAL_CLAUSE_RE.finditer(text_line):
                special_clauses.append(
                    {
                        "pattern": match.group(0),
                        "article_id": article["id"],
                        "source_line": article["source_start_line"] + text_line_offset,
                    }
                )

    all_body_records = [document["document"]["preamble"], *iter_articles(document)]
    body_line_count = sum(
        body["source_end_line"] - body["source_start_line"]
        for body in all_body_records
    )
    body_blank_line_count = sum(
        sum(not line for line in _body_lines(body)) for body in all_body_records
    )

    audit = {
        "source_sha256": source_hash,
        "source_byte_count": len(source_bytes),
        "source_line_count": len(lines),
        "source_character_count": len(source_text),
        "source_blank_line_count": sum(not line for line in lines),
        "body_line_count": body_line_count,
        "body_blank_line_count": body_blank_line_count,
        "paragraph_boundary_rule": "Body line breaks are preserved as LF characters; blank body lines remain empty lines.",
        "separator_count": len(separators),
        "separator_lines": separators,
        "blank_lines_outside_content": blank_lines_outside_content,
        "structural_warnings": structural_warnings,
        "special_numbering": special_clauses,
        "expected_counts": expected,
    }
    return document, audit


def iter_articles(document: dict[str, Any]):
    """Yield articles in their original source order."""
    articles: list[dict[str, Any]] = []
    for section in document["document"]["sections"]:
        articles.extend(section["articles"])
        for chapter in section["chapters"]:
            articles.extend(chapter["articles"])
    yield from sorted(articles, key=lambda item: item["source_start_line"])


def serialize_dataset(document: dict[str, Any]) -> bytes:
    return (json.dumps(document, ensure_ascii=False, indent=2) + "\n").encode("utf-8")


def _body_lines(body: dict[str, Any]) -> list[str]:
    line_count = body["source_end_line"] - body["source_start_line"]
    text = body["text"]
    if line_count == 0:
        return []
    if text == "":
        return [""] * line_count
    result = text.split("\n")
    if len(result) != line_count:
        raise ValueError(
            f"Body line count mismatch for {body.get('id', body.get('original_heading'))}: "
            f"source says {line_count}, text has {len(result)}."
        )
    return result


def reconstruct_content_lines(document: dict[str, Any]) -> list[str]:
    """Rebuild all non-separator source lines from the structured model."""
    model = document["document"]
    result = [model["title"]]
    intro_count = (
        model["introductory_information_source_end_line"]
        - model["introductory_information_source_start_line"]
        + 1
    )
    intro = model["introductory_information"]
    intro_lines = intro.split("\n") if intro else [""] * intro_count
    if len(intro_lines) != intro_count:
        raise ValueError("Introductory information line count does not match its source range.")
    result.extend(intro_lines)

    preamble = model["preamble"]
    result.append(preamble["original_heading"])
    result.extend(_body_lines(preamble))

    def append_article(article: dict[str, Any]) -> None:
        result.append(article["original_heading"])
        result.extend(_body_lines(article))

    for section in model["sections"]:
        result.append(section["original_heading"])
        child_events: list[tuple[int, str, dict[str, Any]]] = []
        child_events.extend(
            (chapter["source_start_line"], "chapter", chapter)
            for chapter in section["chapters"]
        )
        child_events.extend(
            (article["source_start_line"], "article", article)
            for article in section["articles"]
        )
        for _, kind, child in sorted(child_events, key=lambda event: event[0]):
            if kind == "article":
                append_article(child)
                continue
            result.append(child["original_heading"])
            for article in sorted(
                child["articles"], key=lambda item: item["source_start_line"]
            ):
                append_article(article)
    return result


def verify_source_integrity(
    source_text: str, document: dict[str, Any]
) -> dict[str, Any]:
    """Verify exact logical-line preservation except structural separators.

    Line-ending bytes and separator lines are excluded by design. All other
    non-separator lines, including headings, paragraphs, punctuation and
    Unicode characters, must reconstruct exactly and in source order.
    """
    lines = source_text.split("\n")
    if lines and lines[-1] == "" and source_text.endswith("\n"):
        lines.pop()
    lines = [line[:-1] if line.endswith("\r") else line for line in lines]
    expected = [line for line in lines if not SEPARATOR_RE.fullmatch(line)]
    reconstructed = reconstruct_content_lines(document)
    return {
        "verified": reconstructed == expected,
        "comparison_scope": "All decoded source lines except structural ----- separator lines; line-ending bytes excluded.",
        "source_non_separator_line_count": len(expected),
        "reconstructed_line_count": len(reconstructed),
        "first_mismatch_index": next(
            (
                index
                for index, (left, right) in enumerate(zip(expected, reconstructed))
                if left != right
            ),
            None if len(expected) == len(reconstructed) else min(len(expected), len(reconstructed)),
        ),
    }


def validate_document(
    document: dict[str, Any],
    audit: dict[str, Any],
    source_text: str,
    expected_counts: dict[str, int] | None = None,
) -> dict[str, Any]:
    expected = dict(expected_counts or audit["expected_counts"])
    sections = document["document"]["sections"]
    chapters = [chapter for section in sections for chapter in section["chapters"]]
    articles = list(iter_articles(document))
    number_counts = Counter(article["number"] for article in articles)
    chapter_numbers_in_source_order = [_roman_to_int(chapter["number"]) for chapter in chapters]
    section_numbers_in_source_order = [section["number"] for section in sections]
    expected_article_numbers = set(range(1, expected["articles"] + 1))
    expected_chapter_numbers = set(range(1, expected["chapters"] + 1))
    found_article_numbers = set(number_counts)
    found_chapter_numbers = set(chapter_numbers_in_source_order)
    missing = sorted(expected_article_numbers - found_article_numbers)
    duplicate_numbers = sorted(number for number, count in number_counts.items() if count > 1)
    missing_chapter_numbers = sorted(expected_chapter_numbers - found_chapter_numbers)
    duplicate_chapter_numbers = sorted(
        number
        for number, count in Counter(chapter_numbers_in_source_order).items()
        if count > 1
    )
    duplicate_article_locations = [
        {
            "number": number,
            "source_lines": [
                article["source_start_line"]
                for article in articles
                if article["number"] == number
            ],
        }
        for number in duplicate_numbers
    ]
    empty_articles = [article["id"] for article in articles if not article["text"].strip()]
    empty_article_locations = [
        {"id": article["id"], "source_line": article["source_start_line"]}
        for article in articles
        if not article["text"].strip()
    ]
    warnings = list(audit["structural_warnings"])

    actual_source_hash = hashlib.sha256(source_text.encode("utf-8")).hexdigest()
    if actual_source_hash != document["document"]["source_sha256"]:
        warnings.append("Recorded source SHA-256 does not match the source text bytes.")

    for kind, actual in (
        ("sections", len(sections)),
        ("chapters", len(chapters)),
        ("articles", len(articles)),
    ):
        if actual != expected[kind]:
            warnings.append(
                f"Expected {expected[kind]} {kind}, parsed {actual}; source was not repaired."
            )

    if missing_chapter_numbers:
        warnings.append(
            "Missing chapter numbers: "
            + ", ".join(_int_to_roman(number) for number in missing_chapter_numbers)
            + "."
        )
    if duplicate_chapter_numbers:
        warnings.append(
            "Duplicate chapter numbers: "
            + ", ".join(_int_to_roman(number) for number in duplicate_chapter_numbers)
            + "."
        )
    if section_numbers_in_source_order != list(range(1, expected["sections"] + 1)):
        warnings.append("Section ordinal order differs from the expected source sequence.")
    if chapter_numbers_in_source_order != list(range(1, expected["chapters"] + 1)):
        warnings.append("Chapter number order differs from the expected source sequence.")
    if [article["number"] for article in articles] != list(
        range(1, expected["articles"] + 1)
    ):
        warnings.append("Article number order differs from the expected source sequence.")

    for label, items in (("section", sections), ("chapter", chapters), ("article", articles)):
        ids = [item["id"] for item in items]
        if len(ids) != len(set(ids)):
            warnings.append(f"Duplicate {label} IDs detected.")

    if sorted(sections, key=lambda item: item["source_start_line"]) != sections:
        warnings.append("Section order does not match source order.")
    if sorted(chapters, key=lambda item: item["source_start_line"]) != chapters:
        warnings.append("Chapter order does not match source order.")

    for section in sections:
        if section["number"] != SECTION_ORDINALS.get(section["original_number"]):
            warnings.append(f"Section {section['id']} number differs from its original ordinal.")
        section_match = SECTION_RE.fullmatch(section["original_heading"])
        if (
            section_match is None
            or section_match.group(1) != section["original_number"]
            or section_match.group(2) != section["title"]
        ):
            warnings.append(f"Section {section['id']} metadata differs from its original heading.")
        if sorted(section["chapters"], key=lambda item: item["source_start_line"]) != section[
            "chapters"
        ]:
            warnings.append(f"Chapter order in {section['id']} differs from source order.")
        if sorted(section["articles"], key=lambda item: item["source_start_line"]) != section[
            "articles"
        ]:
            warnings.append(f"Direct article order in {section['id']} differs from source order.")
        for chapter in section["chapters"]:
            if sorted(chapter["articles"], key=lambda item: item["source_start_line"]) != chapter[
                "articles"
            ]:
                warnings.append(f"Article order in {chapter['id']} differs from source order.")
            heading_match = CHAPTER_RE.fullmatch(chapter["original_heading"])
            if heading_match is None or heading_match.group(1) != chapter["number"]:
                warnings.append(f"Chapter {chapter['id']} metadata differs from its original heading.")

    section_by_id = {section["id"]: section for section in sections}
    chapter_by_id = {chapter["id"]: chapter for chapter in chapters}
    source_line_count = document["document"]["source_line_count"]
    for label, items in (
        ("section", sections),
        ("chapter", chapters),
        ("article", articles),
        ("preamble", [document["document"]["preamble"]]),
    ):
        for item in items:
            if not (
                1 <= item["source_start_line"] <= item["source_end_line"] <= source_line_count
            ):
                warnings.append(f"{label.title()} {item.get('id', 'preamble')} has an invalid source range.")
    for chapter in chapters:
        section = section_by_id.get(chapter["section_id"])
        if section is None or not (
            section["source_start_line"] <= chapter["source_start_line"] <= section["source_end_line"]
        ):
            warnings.append(f"Chapter {chapter['id']} has an invalid section association.")
    for article in articles:
        section = section_by_id.get(article["section_id"])
        if section is None or not (
            section["source_start_line"] <= article["source_start_line"] <= section["source_end_line"]
        ):
            warnings.append(f"Article {article['id']} has an invalid section association.")
        if article["chapter_id"] is not None:
            chapter = chapter_by_id.get(article["chapter_id"])
            if (
                chapter is None
                or chapter["section_id"] != article["section_id"]
                or not (
                    chapter["source_start_line"]
                    <= article["source_start_line"]
                    <= chapter["source_end_line"]
                )
            ):
                warnings.append(f"Article {article['id']} has an invalid chapter association.")
        elif any(
            chapter["section_id"] == article["section_id"]
            and chapter["source_start_line"]
            <= article["source_start_line"]
            <= chapter["source_end_line"]
            for chapter in chapters
        ):
            warnings.append(
                f"Article {article['id']} omits its containing chapter association."
            )
        if ARTICLE_RE.fullmatch(article["original_heading"]) is None:
            warnings.append(f"Article {article['id']} has a malformed original heading.")
        elif int(ARTICLE_RE.fullmatch(article["original_heading"]).group(1)) != article["number"]:
            warnings.append(f"Article {article['id']} number differs from its original heading.")

    integrity = verify_source_integrity(source_text, document)
    if not integrity["verified"]:
        warnings.append("Parsed non-separator source lines do not reconstruct exactly.")

    return {
        "success": not (warnings or missing or duplicate_numbers or empty_articles),
        "source_sha256": document["document"]["source_sha256"],
        "dataset_sha256": None,
        "counts": {
            "sections": len(sections),
            "chapters": len(chapters),
            "articles": len(articles),
        },
        "expected_counts": expected,
        "missing_chapter_numbers": [
            _int_to_roman(number) for number in missing_chapter_numbers
        ],
        "duplicate_chapter_numbers": [
            _int_to_roman(number) for number in duplicate_chapter_numbers
        ],
        "chapter_numbering_contiguous": not missing_chapter_numbers
        and not duplicate_chapter_numbers
        and chapter_numbers_in_source_order == list(range(1, expected["chapters"] + 1)),
        "section_numbering_contiguous": section_numbers_in_source_order
        == list(range(1, expected["sections"] + 1)),
        "missing_article_numbers": missing,
        "missing_article_count": len(missing),
        "duplicate_article_numbers": duplicate_numbers,
        "duplicate_article_count": len(duplicate_numbers),
        "duplicate_article_locations": duplicate_article_locations,
        "empty_article_ids": empty_articles,
        "empty_article_count": len(empty_articles),
        "empty_article_locations": empty_article_locations,
        "structural_warnings": warnings,
        "structural_warning_count": len(warnings),
        "schema_valid": False,
        "source_integrity": integrity,
        "numbering_contiguous": not missing
        and not duplicate_numbers
        and [article["number"] for article in articles]
        == list(range(1, expected["articles"] + 1)),
        "section_order": [section["original_heading"] for section in sections],
        "chapterless_sections": [
            section["id"]
            for section in sections
            if section["articles"]
        ],
        "separator_count": audit["separator_count"],
        "special_numbering": audit["special_numbering"],
        "unicode_preservation": {
            character: source_text.count(character)
            for character in ("ʻ", "ʼ", "¹", "—", "“", "”")
        },
        "unattached_blank_line_numbers": audit["blank_lines_outside_content"],
    }


def validate_json_schema(
    document: dict[str, Any], schema_path: Path
) -> tuple[bool, list[str]]:
    try:
        import jsonschema
    except ImportError:
        return False, [
            "jsonschema is not installed; install data/constitution/requirements.txt to validate the schema."
        ]

    schema = json.loads(schema_path.read_text(encoding="utf-8"))
    try:
        jsonschema.Draft202012Validator.check_schema(schema)
    except jsonschema.SchemaError as error:
        raise ValueError(f"Invalid JSON Schema at {schema_path}: {error.message}") from error
    validator = jsonschema.Draft202012Validator(schema)
    errors = sorted(validator.iter_errors(document), key=lambda error: list(error.absolute_path))
    return not errors, [
        f"{list(error.absolute_path)}: {error.message}" for error in errors
    ]


def _atomic_write(path: Path, content: bytes) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    temp_path: str | None = None
    output_mode = stat.S_IMODE(path.stat().st_mode) if path.exists() else 0o644
    try:
        with tempfile.NamedTemporaryFile(
            mode="wb", dir=path.parent, prefix=f".{path.name}.", suffix=".tmp", delete=False
        ) as temporary:
            temp_path = temporary.name
            temporary.write(content)
        os.chmod(temp_path, output_mode)
        Path(temp_path).replace(path)
    finally:
        if temp_path is not None:
            Path(temp_path).unlink(missing_ok=True)


def generate(
    source_path: Path = DEFAULT_SOURCE,
    output_path: Path = DEFAULT_OUTPUT,
    schema_path: Path = DEFAULT_SCHEMA,
    report_path: Path = DEFAULT_REPORT,
) -> tuple[dict[str, Any], dict[str, Any]]:
    source_bytes = source_path.read_bytes()
    source_text, _ = _decode_lines(source_bytes)
    document, audit = parse_source_bytes(
        source_bytes,
        source_file=source_path.name,
    )
    dataset_bytes = serialize_dataset(document)
    validation = validate_document(document, audit, source_text)
    validation["dataset_sha256"] = hashlib.sha256(dataset_bytes).hexdigest()
    serialized_document = json.loads(dataset_bytes.decode("utf-8"))
    schema_valid, schema_errors = validate_json_schema(serialized_document, schema_path)
    validation["schema_valid"] = schema_valid
    validation["schema_errors"] = schema_errors
    validation["success"] = validation["success"] and schema_valid

    report = {
        "report_version": SCHEMA_VERSION,
        "source_audit": {
            "source_file": source_path.name,
            "encoding": "UTF-8",
            "byte_count": len(source_bytes),
            "line_count": audit["source_line_count"],
            "character_count": audit["source_character_count"],
            "blank_line_count": audit["source_blank_line_count"],
            "body_line_count": audit["body_line_count"],
            "body_blank_line_count": audit["body_blank_line_count"],
            "paragraph_boundary_rule": audit["paragraph_boundary_rule"],
            "sha256": audit["source_sha256"],
            "title": document["document"]["title"],
            "introductory_information": document["document"]["introductory_information"],
            "preamble": document["document"]["preamble"],
            "sections": [
                {
                    "id": section["id"],
                    "original_heading": section["original_heading"],
                    "source_start_line": section["source_start_line"],
                    "chapter_count": len(section["chapters"]),
                    "direct_article_count": len(section["articles"]),
                }
                for section in document["document"]["sections"]
            ],
            "chapters": [
                {
                    "id": chapter["id"],
                    "number": chapter["number"],
                    "original_heading": chapter["original_heading"],
                    "section_id": chapter["section_id"],
                    "source_start_line": chapter["source_start_line"],
                    "article_count": len(chapter["articles"]),
                }
                for section in document["document"]["sections"]
                for chapter in section["chapters"]
            ],
            "article_heading_count": len(list(iter_articles(document))),
            "separator_count": audit["separator_count"],
            "special_numbering": audit["special_numbering"],
            "apostrophe_and_unicode_counts": validation["unicode_preservation"],
            "blank_lines_outside_content": audit["blank_lines_outside_content"],
            "structural_notes": [
                "The sixth section contains articles 154 and 155 directly and has no chapter heading.",
                "The source has no trailing separator after article 155.",
                "Article headings are recognized only as anchored N-modda. lines; internal 24¹) remains article text.",
            ],
        },
        "validation": validation,
    }
    report_bytes = (json.dumps(report, ensure_ascii=False, indent=2) + "\n").encode("utf-8")

    _atomic_write(output_path, dataset_bytes)
    _atomic_write(report_path, report_bytes)
    return document, report


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=DEFAULT_SOURCE)
    parser.add_argument("--output", type=Path, default=DEFAULT_OUTPUT)
    parser.add_argument("--schema", type=Path, default=DEFAULT_SCHEMA)
    parser.add_argument("--report", type=Path, default=DEFAULT_REPORT)
    args = parser.parse_args(argv)

    try:
        document, report = generate(args.source, args.output, args.schema, args.report)
    except (OSError, json.JSONDecodeError, ParseError, ValueError) as error:
        print(f"Constitution data generation failed: {error}", file=sys.stderr)
        return 2

    validation = report["validation"]
    print(f"Dataset: {args.output}")
    print(f"Report: {args.report}")
    print(
        "Counts: "
        f"{validation['counts']['sections']} sections, "
        f"{validation['counts']['chapters']} chapters, "
        f"{validation['counts']['articles']} articles"
    )
    print(f"JSON Schema: {'PASS' if validation['schema_valid'] else 'FAIL'}")
    print(
        "Source integrity (all non-separator lines, exact order): "
        f"{'PASS' if validation['source_integrity']['verified'] else 'FAIL'}"
    )
    print(f"Structural warnings: {validation['structural_warning_count']}")
    if validation["schema_errors"]:
        for error in validation["schema_errors"]:
            print(f"Schema error: {error}", file=sys.stderr)
    if not validation["success"]:
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
