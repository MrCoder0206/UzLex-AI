import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/database/local_database.dart';
import '../domain/constitution_dataset.dart';

const constitutionDatasetAssetPath =
    'assets/data/constitution/constitution.json';

typedef ConstitutionAssetLoader = Future<String> Function();

/// Imports the validated asset transactionally and owns all Constitution SQL.
class ConstitutionRepository {
  ConstitutionRepository({
    required LocalDatabase database,
    ConstitutionAssetLoader? assetLoader,
  }) : _databaseOwner = database,
       _assetLoader = assetLoader ?? _loadDatasetAsset;

  final LocalDatabase _databaseOwner;
  final ConstitutionAssetLoader _assetLoader;
  Future<void>? _initialization;

  Future<void> initialize() {
    final current = _initialization;
    if (current != null) return current;
    final next = _initializeAndImport();
    _initialization = next;
    return next.catchError((Object error) {
      if (identical(_initialization, next)) _initialization = null;
      throw error;
    });
  }

  Future<void> _initializeAndImport() async {
    final jsonText = await _assetLoader();
    final decoded = jsonDecode(jsonText);
    final dataset = ConstitutionDataset.fromJson(decoded);
    final database = await _databaseOwner.database;
    await _importIfNeeded(database, dataset);
  }

  static Future<String> _loadDatasetAsset() =>
      rootBundle.loadString(constitutionDatasetAssetPath);

  Future<void> _importIfNeeded(
    Database database,
    ConstitutionDataset dataset,
  ) async {
    final document = dataset.document;
    final metadata = await database.query(
      'dataset_metadata',
      where: 'key IN (?, ?)',
      whereArgs: ['source_sha256', 'schema_version'],
    );
    final values = {
      for (final row in metadata)
        row['key']! as String: row['value']! as String,
    };
    final countsMatch = await _recordCountsMatch(database, document);
    if (values['source_sha256'] == document.sourceSha256 &&
        values['schema_version'] == dataset.schemaVersion &&
        countsMatch) {
      return;
    }

    await database.transaction((transaction) async {
      final savedBookmarks = await transaction.query(
        'bookmarks',
        columns: ['article_id', 'created_at'],
      );

      await transaction.delete('bookmarks');
      await transaction.delete('articles');
      await transaction.delete('chapters');
      await transaction.delete('sections');
      await transaction.delete('preamble');

      for (
        var sectionIndex = 0;
        sectionIndex < document.sections.length;
        sectionIndex++
      ) {
        final section = document.sections[sectionIndex];
        await transaction.insert('sections', {
          'id': section.id,
          'number': section.number,
          'original_number': _originalSectionNumber(section.originalHeading),
          'title': section.title,
          'original_heading': section.originalHeading,
          'order_index': sectionIndex,
        });

        for (
          var chapterIndex = 0;
          chapterIndex < section.chapters.length;
          chapterIndex++
        ) {
          final chapter = section.chapters[chapterIndex];
          await transaction.insert('chapters', {
            'id': chapter.id,
            'section_id': chapter.sectionId,
            'number': chapter.number,
            'title': chapter.title,
            'original_heading': chapter.originalHeading,
            'order_index': chapterIndex,
            'source_start_line': chapter.sourceStartLine,
            'source_end_line': chapter.sourceEndLine,
          });
          for (
            var articleIndex = 0;
            articleIndex < chapter.articles.length;
            articleIndex++
          ) {
            await _insertArticle(
              transaction,
              chapter.articles[articleIndex],
              articleIndex,
            );
          }
        }

        for (
          var articleIndex = 0;
          articleIndex < section.articles.length;
          articleIndex++
        ) {
          await _insertArticle(
            transaction,
            section.articles[articleIndex],
            articleIndex,
          );
        }
      }

      final preamble = document.preamble;
      await transaction.insert('preamble', {
        'id': 1,
        'original_heading': preamble.originalHeading,
        'content': preamble.text,
        'source_start_line': preamble.sourceStartLine,
        'source_end_line': preamble.sourceEndLine,
      });

      if (!await _recordCountsMatch(transaction, document)) {
        throw StateError(
          'Imported SQLite record counts do not match the dataset metadata.',
        );
      }

      await transaction.delete('dataset_metadata');
      for (final entry in <String, String>{
        'schema_version': dataset.schemaVersion,
        'source_sha256': document.sourceSha256,
        'title': document.title,
      }.entries) {
        await transaction.insert('dataset_metadata', {
          'key': entry.key,
          'value': entry.value,
        });
      }

      for (final bookmark in savedBookmarks) {
        final articleId = bookmark['article_id']! as String;
        final exists = await transaction.query(
          'articles',
          columns: ['id'],
          where: 'id = ?',
          whereArgs: [articleId],
          limit: 1,
        );
        if (exists.isNotEmpty) {
          await transaction.insert('bookmarks', {
            'article_id': articleId,
            'created_at': bookmark['created_at']! as String,
          });
        }
      }
    });
  }

  Future<void> _insertArticle(
    DatabaseExecutor transaction,
    ConstitutionArticle article,
    int orderIndex,
  ) async {
    await transaction.insert('articles', {
      'id': article.id,
      'number': article.number,
      'original_heading': article.originalHeading,
      'title': article.title,
      'content': article.content,
      'section_id': article.sectionId,
      'chapter_id': article.chapterId,
      'order_index': orderIndex,
      'source_start_line': article.sourceStartLine,
      'source_end_line': article.sourceEndLine,
    });
  }

  Future<bool> _recordCountsMatch(
    DatabaseExecutor database,
    ConstitutionDocument document,
  ) async {
    final sectionCount = Sqflite.firstIntValue(
      await database.rawQuery('SELECT COUNT(*) FROM sections'),
    );
    final chapterCount = Sqflite.firstIntValue(
      await database.rawQuery('SELECT COUNT(*) FROM chapters'),
    );
    final articleCount = Sqflite.firstIntValue(
      await database.rawQuery('SELECT COUNT(*) FROM articles'),
    );
    return sectionCount == document.expectedSections &&
        chapterCount == document.expectedChapters &&
        articleCount == document.expectedArticles;
  }

  String _originalSectionNumber(String heading) =>
      heading.substring(0, heading.indexOf(' BOʻLIM.'));

  Future<ConstitutionHomeData> getHomeData() async {
    await initialize();
    final db = await _databaseOwner.database;
    final titleRows = await db.query(
      'dataset_metadata',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['title'],
      limit: 1,
    );
    final preambleRows = await db.query('preamble', limit: 1);
    final sectionRows = await db.rawQuery('''
      SELECT s.id, s.number, s.title, s.original_heading,
        (SELECT COUNT(*) FROM chapters c WHERE c.section_id = s.id) AS chapter_count,
        (SELECT COUNT(*) FROM articles a WHERE a.section_id = s.id) AS article_count
      FROM sections s ORDER BY s.order_index
    ''');
    final chapterCount = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM chapters'),
    )!;
    final articleCount = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM articles'),
    )!;
    final preamble = preambleRows.first;
    return ConstitutionHomeData(
      title: titleRows.single['value']! as String,
      preambleHeading: preamble['original_heading']! as String,
      preamble: preamble['content']! as String,
      chaptersCount: chapterCount,
      articlesCount: articleCount,
      sections: sectionRows.map(ConstitutionSectionSummary.fromRow).toList(),
    );
  }

  Future<ConstitutionSectionSummary?> getSectionByNumber(int number) async {
    await initialize();
    final db = await _databaseOwner.database;
    final rows = await db.rawQuery(
      '''
      SELECT s.id, s.number, s.title, s.original_heading,
        (SELECT COUNT(*) FROM chapters c WHERE c.section_id = s.id) AS chapter_count,
        (SELECT COUNT(*) FROM articles a WHERE a.section_id = s.id) AS article_count
      FROM sections s WHERE s.number = ? LIMIT 1
    ''',
      [number],
    );
    return rows.isEmpty
        ? null
        : ConstitutionSectionSummary.fromRow(rows.single);
  }

  Future<List<ConstitutionChapterSummary>> getChaptersForSection(
    String sectionId,
  ) async {
    await initialize();
    final db = await _databaseOwner.database;
    final rows = await db.rawQuery(
      '''
      SELECT c.id, c.number, c.title, c.original_heading, c.section_id,
        s.title AS section_title,
        (SELECT COUNT(*) FROM articles a WHERE a.chapter_id = c.id) AS article_count
      FROM chapters c JOIN sections s ON s.id = c.section_id
      WHERE c.section_id = ? ORDER BY c.order_index
    ''',
      [sectionId],
    );
    return rows.map(ConstitutionChapterSummary.fromRow).toList();
  }

  Future<ConstitutionChapterSummary?> getChapter(String chapterId) async {
    await initialize();
    final db = await _databaseOwner.database;
    final rows = await db.rawQuery(
      '''
      SELECT c.id, c.number, c.title, c.original_heading, c.section_id,
        s.title AS section_title,
        (SELECT COUNT(*) FROM articles a WHERE a.chapter_id = c.id) AS article_count
      FROM chapters c JOIN sections s ON s.id = c.section_id
      WHERE c.id = ? LIMIT 1
    ''',
      [chapterId],
    );
    return rows.isEmpty
        ? null
        : ConstitutionChapterSummary.fromRow(rows.single);
  }

  Future<List<ConstitutionArticleRecord>> getArticlesForChapter(
    String chapterId,
  ) async {
    await initialize();
    final db = await _databaseOwner.database;
    final rows = await db.rawQuery(
      '''
      ${_articleSelect()}
      WHERE a.chapter_id = ? ORDER BY a.order_index
    ''',
      [chapterId],
    );
    return rows.map(ConstitutionArticleRecord.fromRow).toList();
  }

  Future<List<ConstitutionArticleRecord>> getDirectArticlesForSection(
    String sectionId,
  ) async {
    await initialize();
    final db = await _databaseOwner.database;
    final rows = await db.rawQuery(
      '''
      ${_articleSelect()}
      WHERE a.section_id = ? AND a.chapter_id IS NULL ORDER BY a.order_index
    ''',
      [sectionId],
    );
    return rows.map(ConstitutionArticleRecord.fromRow).toList();
  }

  Future<ConstitutionArticleRecord?> getArticleByNumber(int number) async {
    await initialize();
    final db = await _databaseOwner.database;
    final rows = await db.rawQuery(
      '${_articleSelect()} WHERE a.number = ? LIMIT 1',
      [number],
    );
    return rows.isEmpty ? null : ConstitutionArticleRecord.fromRow(rows.single);
  }

  Future<ConstitutionArticleRecord?> getAdjacentArticle(
    int number, {
    required bool previous,
  }) async {
    await initialize();
    final db = await _databaseOwner.database;
    final operator = previous ? '<' : '>';
    final order = previous ? 'DESC' : 'ASC';
    final rows = await db.rawQuery(
      '${_articleSelect()} WHERE a.number $operator ? ORDER BY a.number $order LIMIT 1',
      [number],
    );
    return rows.isEmpty ? null : ConstitutionArticleRecord.fromRow(rows.single);
  }

  Future<List<ConstitutionSearchResult>> searchArticles(String rawQuery) async {
    final query = rawQuery.trim();
    if (query.isEmpty) return const [];
    await initialize();
    final db = await _databaseOwner.database;
    final exactNumber = int.tryParse(query);
    late final List<Map<String, Object?>> rows;
    if (exactNumber != null) {
      rows = await db.rawQuery(
        '${_articleSelect()} WHERE a.number = ? ORDER BY a.number LIMIT 100',
        [exactNumber],
      );
    } else {
      final normalized = _normalizeSearch(query);
      final variants = {
        for (final apostrophe in _apostropheVariants)
          _escapeLike(normalized.replaceAll("'", apostrophe)),
      };
      final clauses = <String>[];
      final args = <Object?>[];
      for (final variant in variants) {
        final pattern = '%$variant%';
        clauses.add('''
          a.content LIKE ? ESCAPE '\\' COLLATE NOCASE OR
          COALESCE(a.title, '') LIKE ? ESCAPE '\\' COLLATE NOCASE OR
          s.title LIKE ? ESCAPE '\\' COLLATE NOCASE OR
          COALESCE(c.title, '') LIKE ? ESCAPE '\\' COLLATE NOCASE
        ''');
        args.addAll([pattern, pattern, pattern, pattern]);
      }
      rows = await db.rawQuery('''
        ${_articleSelect()}
        WHERE (${clauses.join(' OR ')})
        ORDER BY a.number LIMIT 100
      ''', args);
    }
    return rows
        .map(ConstitutionArticleRecord.fromRow)
        .map(
          (article) => ConstitutionSearchResult(
            article: article,
            preview: _preview(article.content, query),
          ),
        )
        .toList(growable: false);
  }

  Future<bool> isBookmarked(String articleId) async {
    await initialize();
    final db = await _databaseOwner.database;
    final rows = await db.query(
      'bookmarks',
      columns: ['article_id'],
      where: 'article_id = ?',
      whereArgs: [articleId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<void> addBookmark(String articleId) async {
    await initialize();
    final db = await _databaseOwner.database;
    final article = await db.query(
      'articles',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [articleId],
      limit: 1,
    );
    if (article.isEmpty) throw StateError('Article $articleId was not found.');
    await db.insert('bookmarks', {
      'article_id': articleId,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> removeBookmark(String articleId) async {
    await initialize();
    final db = await _databaseOwner.database;
    await db.delete(
      'bookmarks',
      where: 'article_id = ?',
      whereArgs: [articleId],
    );
  }

  Future<List<ConstitutionArticleRecord>> getBookmarkedArticles() async {
    await initialize();
    final db = await _databaseOwner.database;
    final rows = await db.rawQuery('''
      ${_articleSelect()}
      JOIN bookmarks b ON b.article_id = a.id
      ORDER BY b.created_at DESC, a.number
    ''');
    return rows.map(ConstitutionArticleRecord.fromRow).toList();
  }

  Future<Map<String, int>> getRecordCounts() async {
    await initialize();
    final db = await _databaseOwner.database;
    return {
      'sections': Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM sections'),
      )!,
      'chapters': Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM chapters'),
      )!,
      'articles': Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM articles'),
      )!,
    };
  }

  Future<int> getBookmarkCount() async {
    await initialize();
    final db = await _databaseOwner.database;
    return Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM bookmarks'),
    )!;
  }

  Future<ConstitutionPreamble?> getPreamble() async {
    await initialize();
    final db = await _databaseOwner.database;
    final rows = await db.query('preamble', where: 'id = 1', limit: 1);
    if (rows.isEmpty) return null;
    final row = rows.single;
    return ConstitutionPreamble(
      originalHeading: row['original_heading']! as String,
      text: row['content']! as String,
      sourceStartLine: row['source_start_line']! as int,
      sourceEndLine: row['source_end_line']! as int,
    );
  }

  static String _articleSelect() => '''
    SELECT a.id, a.number, a.original_heading, a.title, a.content,
      a.section_id, s.title AS section_title,
      a.chapter_id, c.number AS chapter_number, c.title AS chapter_title
    FROM articles a
    JOIN sections s ON s.id = a.section_id
    LEFT JOIN chapters c ON c.id = a.chapter_id
  ''';

  static const _apostropheVariants = ["'", 'ʼ', 'ʻ', '‘', '’'];
  static final _apostrophePattern = RegExp("['ʼʻ‘’]");

  static String _normalizeSearch(String value) =>
      value.toLowerCase().replaceAll(_apostrophePattern, "'");

  static String _escapeLike(String value) => value
      .replaceAll(r'\', r'\\')
      .replaceAll('%', r'\%')
      .replaceAll('_', r'\_');

  static String _preview(String content, String query) {
    final normalizedContent = _normalizeSearch(content);
    final normalizedQuery = _normalizeSearch(query);
    final matchIndex = normalizedContent.indexOf(normalizedQuery);
    final start = matchIndex < 0
        ? 0
        : (matchIndex - 48).clamp(0, content.length);
    final end = (start + 150).clamp(0, content.length);
    return '${start > 0 ? '…' : ''}${content.substring(start, end)}'
        '${end < content.length ? '…' : ''}';
  }
}

class ConstitutionHomeData {
  const ConstitutionHomeData({
    required this.title,
    required this.preambleHeading,
    required this.preamble,
    required this.chaptersCount,
    required this.articlesCount,
    required this.sections,
  });

  final String title;
  final String preambleHeading;
  final String preamble;
  final int chaptersCount;
  final int articlesCount;
  final List<ConstitutionSectionSummary> sections;
}

class ConstitutionSectionSummary {
  const ConstitutionSectionSummary({
    required this.id,
    required this.number,
    required this.title,
    required this.originalHeading,
    required this.chapterCount,
    required this.articleCount,
  });

  final String id;
  final int number;
  final String title;
  final String originalHeading;
  final int chapterCount;
  final int articleCount;

  factory ConstitutionSectionSummary.fromRow(Map<String, Object?> row) =>
      ConstitutionSectionSummary(
        id: row['id']! as String,
        number: row['number']! as int,
        title: row['title']! as String,
        originalHeading: row['original_heading']! as String,
        chapterCount: row['chapter_count']! as int,
        articleCount: row['article_count']! as int,
      );
}

class ConstitutionChapterSummary {
  const ConstitutionChapterSummary({
    required this.id,
    required this.number,
    required this.title,
    required this.originalHeading,
    required this.sectionId,
    required this.sectionTitle,
    required this.articleCount,
  });

  final String id;
  final String number;
  final String title;
  final String originalHeading;
  final String sectionId;
  final String sectionTitle;
  final int articleCount;

  factory ConstitutionChapterSummary.fromRow(Map<String, Object?> row) =>
      ConstitutionChapterSummary(
        id: row['id']! as String,
        number: row['number']! as String,
        title: row['title']! as String,
        originalHeading: row['original_heading']! as String,
        sectionId: row['section_id']! as String,
        sectionTitle: row['section_title']! as String,
        articleCount: row['article_count']! as int,
      );
}
