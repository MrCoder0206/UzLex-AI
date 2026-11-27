import hashlib
import json
from pathlib import Path
import unittest

import jsonschema

from tools.constitution_parser import (
    ParseError,
    iter_articles,
    parse_source_bytes,
    serialize_dataset,
    validate_document,
    verify_source_integrity,
)


ROOT = Path(__file__).resolve().parents[1]
SCHEMA_PATH = ROOT / "data/constitution/schema.json"
EXPECTED = {"sections": 2, "chapters": 1, "articles": 3}


def fixture_source(
    *, article_numbers: tuple[int, ...] = (1, 2, 3), empty_article: int | None = None
) -> bytes:
    lines = [
        "SYNTHETIC CONSTITUTION TITLE",
        "Synthetic adoption information.",
        "MUQADDIMA",
        "Synthetic preamble, oʻzbekcha matn.",
        "",
        "A second preamble paragraph.",
        "-----",
        "BIRINCHI BOʻLIM. Sinov bo‘limi",
        "I bob. Sinov bobi",
    ]
    for index, number in enumerate(article_numbers):
        if index == 2:
            lines.append("IKKINCHI BOʻLIM. Bevosita moddali bo‘lim")
        lines.append(f"{number}-modda.")
        if number != empty_article:
            if number == 1:
                lines.extend(
                    [
                        "Birinchi satr.",
                        "",
                        "Ikkinchi satr; oʻ, gʻ, ʼ.",
                        "24¹) ichki raqamlangan band.",
                    ]
                )
            else:
                lines.append(f"Synthetic {number}-article body.")
        if index < len(article_numbers) - 1:
            lines.append("-----")
    return ("\n".join(lines) + "\n").encode("utf-8")


class ConstitutionParserTests(unittest.TestCase):
    def setUp(self) -> None:
        self.source = fixture_source()
        self.source_text = self.source.decode("utf-8")
        self.document, self.audit = parse_source_bytes(
            self.source,
            source_file="fixture.txt",
            expected_counts=EXPECTED,
        )
        self.articles = list(iter_articles(self.document))

    def test_extracts_document_title_and_introductory_information(self) -> None:
        model = self.document["document"]
        self.assertEqual(model["title"], "SYNTHETIC CONSTITUTION TITLE")
        self.assertEqual(
            model["introductory_information"], "Synthetic adoption information."
        )

    def test_extracts_preamble_heading_and_complete_text(self) -> None:
        preamble = self.document["document"]["preamble"]
        self.assertEqual(preamble["original_heading"], "MUQADDIMA")
        self.assertEqual(
            preamble["text"], "Synthetic preamble, oʻzbekcha matn.\n\nA second preamble paragraph."
        )

    def test_detects_sections_in_source_order(self) -> None:
        sections = self.document["document"]["sections"]
        self.assertEqual(len(sections), 2)
        self.assertEqual([section["number"] for section in sections], [1, 2])
        self.assertEqual(
            sections[0]["original_heading"], "BIRINCHI BOʻLIM. Sinov bo‘limi"
        )

    def test_detects_roman_chapter_number_and_heading(self) -> None:
        chapter = self.document["document"]["sections"][0]["chapters"][0]
        self.assertEqual(chapter["number"], "I")
        self.assertEqual(chapter["original_heading"], "I bob. Sinov bobi")

    def test_detects_articles_with_stable_ids_and_integer_numbers(self) -> None:
        self.assertEqual([article["number"] for article in self.articles], [1, 2, 3])
        self.assertEqual(
            [article["id"] for article in self.articles],
            ["article-001", "article-002", "article-003"],
        )
        self.assertTrue(all(isinstance(article["number"], int) for article in self.articles))

    def test_article_associations_follow_source_hierarchy(self) -> None:
        self.assertEqual(self.articles[0]["section_id"], "section-01")
        self.assertEqual(self.articles[0]["chapter_id"], "chapter-01")
        self.assertEqual(self.articles[2]["section_id"], "section-02")

    def test_article_without_chapter_is_kept_at_section_level(self) -> None:
        self.assertIsNone(self.articles[2]["chapter_id"])
        self.assertEqual(len(self.document["document"]["sections"][1]["chapters"]), 0)
        self.assertEqual(len(self.document["document"]["sections"][1]["articles"]), 1)

    def test_paragraph_and_blank_line_boundaries_are_preserved(self) -> None:
        self.assertEqual(
            self.articles[0]["text"],
            "Birinchi satr.\n\nIkkinchi satr; oʻ, gʻ, ʼ.\n24¹) ichki raqamlangan band.",
        )

    def test_unicode_characters_and_apostrophe_variants_are_not_normalized(self) -> None:
        body = self.articles[0]["text"]
        for character in ("ʻ", "ʼ", "¹"):
            self.assertIn(character, body)
        self.assertIn("oʻ", body)
        self.assertIn("gʻ", body)

    def test_special_clause_numbering_stays_inside_article_body(self) -> None:
        self.assertIn("24¹)", self.articles[0]["text"])
        self.assertEqual(len(self.articles), 3)
        self.assertEqual(len(self.audit["special_numbering"]), 1)

    def test_separator_lines_do_not_create_articles(self) -> None:
        self.assertEqual(self.audit["separator_count"], 3)
        self.assertEqual(len(self.articles), 3)

    def test_duplicate_article_numbers_are_reported(self) -> None:
        duplicate_source = fixture_source(article_numbers=(1, 1, 3))
        document, audit = parse_source_bytes(
            duplicate_source, expected_counts=EXPECTED
        )
        result = validate_document(
            document, audit, duplicate_source.decode("utf-8"), EXPECTED
        )
        self.assertEqual(result["duplicate_article_numbers"], [1])
        self.assertFalse(result["success"])

    def test_missing_article_numbers_are_reported(self) -> None:
        missing_source = fixture_source(article_numbers=(1, 3))
        document, audit = parse_source_bytes(missing_source, expected_counts=EXPECTED)
        result = validate_document(document, audit, missing_source.decode("utf-8"), EXPECTED)
        self.assertEqual(result["missing_article_numbers"], [2])
        self.assertFalse(result["numbering_contiguous"])

    def test_empty_article_body_is_reported(self) -> None:
        empty_source = fixture_source(empty_article=2)
        document, audit = parse_source_bytes(empty_source, expected_counts=EXPECTED)
        result = validate_document(document, audit, empty_source.decode("utf-8"), EXPECTED)
        self.assertEqual(result["empty_article_ids"], ["article-002"])

    def test_source_checksum_uses_exact_input_bytes(self) -> None:
        self.assertEqual(
            self.document["document"]["source_sha256"],
            hashlib.sha256(self.source).hexdigest(),
        )

    def test_json_generation_is_deterministic(self) -> None:
        self.assertEqual(serialize_dataset(self.document), serialize_dataset(self.document))
        reparsed, _ = parse_source_bytes(
            self.source, source_file="fixture.txt", expected_counts=EXPECTED
        )
        self.assertEqual(serialize_dataset(self.document), serialize_dataset(reparsed))

    def test_non_separator_source_lines_round_trip_exactly(self) -> None:
        result = verify_source_integrity(self.source_text, self.document)
        self.assertTrue(result["verified"], result)
        self.assertEqual(
            result["source_non_separator_line_count"], result["reconstructed_line_count"]
        )

    def test_json_schema_accepts_the_parsed_document(self) -> None:
        schema = json.loads(SCHEMA_PATH.read_text(encoding="utf-8"))
        jsonschema.Draft202012Validator.check_schema(schema)
        jsonschema.Draft202012Validator(schema).validate(self.document)

    def test_malformed_article_heading_stops_parsing(self) -> None:
        malformed = self.source.replace(b"1-modda.", b"1-modda", 1)
        with self.assertRaisesRegex(ParseError, "Malformed structural heading"):
            parse_source_bytes(malformed, expected_counts=EXPECTED)

    def test_invalid_utf8_is_rejected(self) -> None:
        with self.assertRaisesRegex(ParseError, "not valid UTF-8"):
            parse_source_bytes(b"\xff\xfe")


if __name__ == "__main__":
    unittest.main()
