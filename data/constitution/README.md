# Constitution structured dataset

## Source and scope

The canonical source is the repository root file `lex.txt`. It is read as UTF-8 and is never changed by the parser. The generated `constitution.json` is the single structured copy of the source for future mobile import and backend retrieval work. This phase does not implement SQLite import, offline search, backend endpoints, Gemini or RAG.

The dataset uses schema version `1.0` and language tag `uz-Latn`. It contains document metadata, introductory/adoption information, a separate preamble, ordered sections, chapters and articles. A section may contain articles directly. In the current source, the sixth section contains articles 154 and 155 without a chapter heading; the parser preserves that structure instead of inventing a chapter.

Section, chapter and article records retain their original headings and source line ranges. Stable IDs are ordinal for sections and chapters (`section-01`, `chapter-01`) and are based on the integer article number (`article-001`). They contain no random values or timestamps.

## Files

- `constitution.json` — complete structured dataset.
- `schema.json` — JSON Schema Draft 2020-12 for the dataset.
- `validation-report.json` — deterministic source audit, counts, schema result, warnings and integrity result from the most recent generation.
- `requirements.txt` — optional validation dependency (`jsonschema`); the parser itself uses only the Python standard library.

## Regenerate and validate

From the repository root:

```bash
python3 -m pip install -r data/constitution/requirements.txt
python3 tools/constitution_parser.py
python3 -m unittest discover -s tests -v
```

The parser writes `constitution.json` and `validation-report.json` atomically. It validates the output against `schema.json` and exits nonzero if the expected structure, article numbering, associations, schema or source integrity checks fail. It reports discrepancies; it never creates or repairs missing legal content.

## Text preservation and integrity

The parser recognizes only anchored structural headings: the exact `MUQADDIMA` heading, known section ordinals followed by `BOʻLIM.`, Roman-numeral `bob.` headings, and a complete `N-modda.` line. A numbered reference or clause such as `24¹)` remains in the article body. `-----` lines are treated as structural separators, not as article boundaries.

Body lines are joined with `\n` without trimming, spelling correction, apostrophe replacement, Unicode normalization or punctuation changes. Original headings are stored separately. Paragraph order and any blank lines within a body are retained. The integrity check reconstructs every non-separator source line in order and compares it exactly to the decoded source. Source line-ending bytes and `-----` separator lines are excluded from that comparison and are recorded as source formatting, not legal text. The source SHA-256 covers the original input bytes.

## Known limitations

The parser intentionally models the heading conventions found in this `lex.txt` edition. A different edition or a changed heading format stops parsing with a line-numbered error and requires review. Article references inside legal text are not resolved. Validation establishes structural completeness and exact preservation of decoded non-separator lines; it does not verify the legal authority or currency of the source document.
