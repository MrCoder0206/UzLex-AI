/// Typed representation of the validated Phase 3 JSON dataset.
class ConstitutionDataset {
  const ConstitutionDataset({
    required this.schemaVersion,
    required this.document,
  });

  final String schemaVersion;
  final ConstitutionDocument document;

  factory ConstitutionDataset.fromJson(Object? json) {
    final root = _object(json, 'dataset');
    final version = _string(root['schema_version'], 'schema_version');
    if (version != '1.0') {
      throw FormatException(
        'Unsupported Constitution dataset schema $version.',
      );
    }
    return ConstitutionDataset(
      schemaVersion: version,
      document: ConstitutionDocument.fromJson(root['document']),
    );
  }
}

class ConstitutionDocument {
  const ConstitutionDocument({
    required this.title,
    required this.language,
    required this.sourceFile,
    required this.sourceSha256,
    required this.expectedSections,
    required this.expectedChapters,
    required this.expectedArticles,
    required this.preamble,
    required this.sections,
  });

  final String title;
  final String language;
  final String sourceFile;
  final String sourceSha256;
  final int expectedSections;
  final int expectedChapters;
  final int expectedArticles;
  final ConstitutionPreamble preamble;
  final List<ConstitutionSection> sections;

  factory ConstitutionDocument.fromJson(Object? json) {
    final map = _object(json, 'document');
    final expected = _object(map['expected_counts'], 'expected_counts');
    final sections = _list(
      map['sections'],
      'sections',
    ).map(ConstitutionSection.fromJson).toList(growable: false);
    final document = ConstitutionDocument(
      title: _string(map['title'], 'document.title'),
      language: _string(map['language'], 'document.language'),
      sourceFile: _string(map['source_file'], 'document.source_file'),
      sourceSha256: _string(map['source_sha256'], 'document.source_sha256'),
      expectedSections: _integer(
        expected['sections'],
        'expected_counts.sections',
      ),
      expectedChapters: _integer(
        expected['chapters'],
        'expected_counts.chapters',
      ),
      expectedArticles: _integer(
        expected['articles'],
        'expected_counts.articles',
      ),
      preamble: ConstitutionPreamble.fromJson(map['preamble']),
      sections: sections,
    );
    document.validate();
    return document;
  }

  List<ConstitutionArticle> get articles {
    final result = <ConstitutionArticle>[];
    for (final section in sections) {
      result.addAll(section.articles);
      for (final chapter in section.chapters) {
        result.addAll(chapter.articles);
      }
    }
    result.sort(
      (left, right) => left.sourceStartLine.compareTo(right.sourceStartLine),
    );
    return result;
  }

  int get chapterCount =>
      sections.fold(0, (sum, section) => sum + section.chapters.length);

  void validate() {
    if (sections.length != expectedSections ||
        chapterCount != expectedChapters) {
      throw FormatException(
        'Dataset counts differ from metadata: ${sections.length} sections, '
        '$chapterCount chapters.',
      );
    }
    final articleList = articles;
    if (articleList.length != expectedArticles) {
      throw FormatException(
        'Dataset has ${articleList.length} articles; expected $expectedArticles.',
      );
    }

    final sectionIds = <String>{};
    final chapterIds = <String>{};
    final articleIds = <String>{};
    final articleNumbers = <int>{};
    for (var sectionIndex = 0; sectionIndex < sections.length; sectionIndex++) {
      final section = sections[sectionIndex];
      if (section.id !=
              'section-${section.number.toString().padLeft(2, '0')}' ||
          section.number != sectionIndex + 1 ||
          !sectionIds.add(section.id)) {
        throw FormatException(
          'Invalid, duplicate or out-of-order section ${section.id}.',
        );
      }
      for (
        var chapterIndex = 0;
        chapterIndex < section.chapters.length;
        chapterIndex++
      ) {
        final chapter = section.chapters[chapterIndex];
        if (!chapterIds.add(chapter.id) || chapter.sectionId != section.id) {
          throw FormatException('Invalid or duplicate chapter ${chapter.id}.');
        }
        if (chapter.originalHeading !=
            '${chapter.number} bob. ${chapter.title}') {
          throw FormatException('Chapter heading mismatch for ${chapter.id}.');
        }
      }
      for (final article in section.articles) {
        _validateArticle(article, section, null, articleIds, articleNumbers);
      }
      for (final chapter in section.chapters) {
        for (final article in chapter.articles) {
          _validateArticle(
            article,
            section,
            chapter,
            articleIds,
            articleNumbers,
          );
        }
      }
    }
    final orderedNumbers = articleList
        .map((article) => article.number)
        .toList();
    for (var index = 0; index < expectedArticles; index++) {
      if (orderedNumbers[index] != index + 1) {
        throw FormatException(
          'Article order mismatch at position ${index + 1}: found ${orderedNumbers[index]}.',
        );
      }
    }
  }

  void _validateArticle(
    ConstitutionArticle article,
    ConstitutionSection section,
    ConstitutionChapter? chapter,
    Set<String> articleIds,
    Set<int> articleNumbers,
  ) {
    if (!articleIds.add(article.id) || !articleNumbers.add(article.number)) {
      throw FormatException('Duplicate article ID or number at ${article.id}.');
    }
    if (article.id != 'article-${article.number.toString().padLeft(3, '0')}' ||
        article.originalHeading != '${article.number}-modda.' ||
        article.sectionId != section.id ||
        article.chapterId != chapter?.id ||
        article.content.trim().isEmpty) {
      throw FormatException(
        'Invalid heading, hierarchy or text for ${article.id}.',
      );
    }
  }
}

class ConstitutionPreamble {
  const ConstitutionPreamble({
    required this.originalHeading,
    required this.text,
    required this.sourceStartLine,
    required this.sourceEndLine,
  });

  final String originalHeading;
  final String text;
  final int sourceStartLine;
  final int sourceEndLine;

  factory ConstitutionPreamble.fromJson(Object? json) {
    final map = _object(json, 'preamble');
    return ConstitutionPreamble(
      originalHeading: _string(
        map['original_heading'],
        'preamble.original_heading',
      ),
      text: _string(map['text'], 'preamble.text'),
      sourceStartLine: _integer(
        map['source_start_line'],
        'preamble.source_start_line',
      ),
      sourceEndLine: _integer(
        map['source_end_line'],
        'preamble.source_end_line',
      ),
    );
  }
}

class ConstitutionSection {
  const ConstitutionSection({
    required this.id,
    required this.number,
    required this.title,
    required this.originalHeading,
    required this.sourceStartLine,
    required this.sourceEndLine,
    required this.chapters,
    required this.articles,
  });

  final String id;
  final int number;
  final String title;
  final String originalHeading;
  final int sourceStartLine;
  final int sourceEndLine;
  final List<ConstitutionChapter> chapters;
  final List<ConstitutionArticle> articles;

  factory ConstitutionSection.fromJson(Object? json) {
    final map = _object(json, 'section');
    return ConstitutionSection(
      id: _string(map['id'], 'section.id'),
      number: _integer(map['number'], 'section.number'),
      title: _string(map['title'], 'section.title'),
      originalHeading: _string(
        map['original_heading'],
        'section.original_heading',
      ),
      sourceStartLine: _integer(
        map['source_start_line'],
        'section.source_start_line',
      ),
      sourceEndLine: _integer(
        map['source_end_line'],
        'section.source_end_line',
      ),
      chapters: _list(
        map['chapters'],
        'section.chapters',
      ).map(ConstitutionChapter.fromJson).toList(growable: false),
      articles: _list(
        map['articles'],
        'section.articles',
      ).map(ConstitutionArticle.fromJson).toList(growable: false),
    );
  }
}

class ConstitutionChapter {
  const ConstitutionChapter({
    required this.id,
    required this.number,
    required this.title,
    required this.originalHeading,
    required this.sectionId,
    required this.sourceStartLine,
    required this.sourceEndLine,
    required this.articles,
  });

  final String id;
  final String number;
  final String title;
  final String originalHeading;
  final String sectionId;
  final int sourceStartLine;
  final int sourceEndLine;
  final List<ConstitutionArticle> articles;

  factory ConstitutionChapter.fromJson(Object? json) {
    final map = _object(json, 'chapter');
    return ConstitutionChapter(
      id: _string(map['id'], 'chapter.id'),
      number: _string(map['number'], 'chapter.number'),
      title: _string(map['title'], 'chapter.title'),
      originalHeading: _string(
        map['original_heading'],
        'chapter.original_heading',
      ),
      sectionId: _string(map['section_id'], 'chapter.section_id'),
      sourceStartLine: _integer(
        map['source_start_line'],
        'chapter.source_start_line',
      ),
      sourceEndLine: _integer(
        map['source_end_line'],
        'chapter.source_end_line',
      ),
      articles: _list(
        map['articles'],
        'chapter.articles',
      ).map(ConstitutionArticle.fromJson).toList(growable: false),
    );
  }
}

class ConstitutionArticle {
  const ConstitutionArticle({
    required this.id,
    required this.number,
    required this.originalHeading,
    required this.content,
    required this.sectionId,
    required this.chapterId,
    required this.sourceStartLine,
    required this.sourceEndLine,
    this.title,
  });

  final String id;
  final int number;
  final String originalHeading;
  final String content;
  final String sectionId;
  final String? chapterId;
  final int sourceStartLine;
  final int sourceEndLine;
  final String? title;

  factory ConstitutionArticle.fromJson(Object? json) {
    final map = _object(json, 'article');
    return ConstitutionArticle(
      id: _string(map['id'], 'article.id'),
      number: _integer(map['number'], 'article.number'),
      originalHeading: _string(
        map['original_heading'],
        'article.original_heading',
      ),
      content: _string(map['text'], 'article.text'),
      sectionId: _string(map['section_id'], 'article.section_id'),
      chapterId: map['chapter_id'] == null
          ? null
          : _string(map['chapter_id'], 'article.chapter_id'),
      sourceStartLine: _integer(
        map['source_start_line'],
        'article.source_start_line',
      ),
      sourceEndLine: _integer(
        map['source_end_line'],
        'article.source_end_line',
      ),
      title: map['title'] == null
          ? null
          : _string(map['title'], 'article.title'),
    );
  }
}

class ConstitutionArticleRecord {
  const ConstitutionArticleRecord({
    required this.id,
    required this.number,
    required this.originalHeading,
    required this.content,
    required this.sectionId,
    required this.sectionTitle,
    required this.chapterId,
    required this.chapterNumber,
    required this.chapterTitle,
    this.title,
  });

  final String id;
  final int number;
  final String originalHeading;
  final String content;
  final String sectionId;
  final String sectionTitle;
  final String? chapterId;
  final String? chapterNumber;
  final String? chapterTitle;
  final String? title;

  factory ConstitutionArticleRecord.fromRow(Map<String, Object?> row) =>
      ConstitutionArticleRecord(
        id: row['id']! as String,
        number: row['number']! as int,
        originalHeading: row['original_heading']! as String,
        content: row['content']! as String,
        sectionId: row['section_id']! as String,
        sectionTitle: row['section_title']! as String,
        chapterId: row['chapter_id'] as String?,
        chapterNumber: row['chapter_number'] as String?,
        chapterTitle: row['chapter_title'] as String?,
        title: row['title'] as String?,
      );
}

class ConstitutionSearchResult {
  const ConstitutionSearchResult({
    required this.article,
    required this.preview,
  });

  final ConstitutionArticleRecord article;
  final String preview;
}

Map<String, Object?> _object(Object? value, String field) {
  if (value is Map<String, Object?>) return value;
  if (value is Map) return value.cast<String, Object?>();
  throw FormatException('Expected an object at $field.');
}

List<Object?> _list(Object? value, String field) {
  if (value is List) return value.cast<Object?>();
  throw FormatException('Expected a list at $field.');
}

String _string(Object? value, String field) {
  if (value is String) return value;
  throw FormatException('Expected text at $field.');
}

int _integer(Object? value, String field) {
  if (value is int) return value;
  throw FormatException('Expected an integer at $field.');
}
