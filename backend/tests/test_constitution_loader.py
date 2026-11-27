"""Unit tests for the Constitution JSON loader."""

from __future__ import annotations

from app.services.constitution_loader import load_constitution


def test_load_constitution_counts() -> None:
    data = load_constitution()

    assert len(data.articles) == 155
    assert data.language == "uz-Latn"
    assert data.preamble_text


def test_section_6_direct_articles_have_no_chapter() -> None:
    data = load_constitution()

    for num in (154, 155):
        art = data.article_by_number(num)
        assert art is not None
        assert art.section_id == "section-06"
        assert art.chapter_id is None
        assert art.chapter_title is None


def test_article_lookup_and_special_characters_preserved() -> None:
    data = load_constitution()

    art_1 = data.article_by_id("article-001")
    assert art_1 is not None
    assert art_1.number == 1
    assert art_1.section_title == "ASOSIY PRINSIPLAR"
    assert art_1.chapter_title == "Davlat suvereniteti"

    # Article 109 contains superscript '24¹)' in original text — must stay intact
    art_109 = data.article_by_number(109)
    assert art_109 is not None
    assert "24¹" in art_109.text
