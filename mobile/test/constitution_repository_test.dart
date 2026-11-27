import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uzlex_ai/core/database/local_database.dart';
import 'package:uzlex_ai/features/constitution/data/constitution_repository.dart';

void main() {
  late Directory temp;
  late LocalDatabase database;
  late ConstitutionRepository repository;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('uzlex-reader-');
    database = LocalDatabase(
      factory: databaseFactoryFfi,
      databasePath: path.join(temp.path, 'test.db'),
    );
    repository = ConstitutionRepository(
      database: database,
      assetLoader: () =>
          File('../data/constitution/constitution.json').readAsString(),
    );
  });

  tearDown(() async {
    await database.close();
    await temp.delete(recursive: true);
  });

  test(
    'imports verified dataset with associations and is idempotent',
    () async {
      await repository.initialize();
      expect(await repository.getRecordCounts(), {
        'sections': 6,
        'chapters': 27,
        'articles': 155,
      });
      await repository.initialize();
      expect(await repository.getRecordCounts(), {
        'sections': 6,
        'chapters': 27,
        'articles': 155,
      });
      final section = await repository.getSectionByNumber(6);
      expect(section, isNotNull);
      expect(
        (await repository.getDirectArticlesForSection(
          section!.id,
        )).map((a) => a.number),
        [154, 155],
      );
      expect((await repository.getArticleByNumber(155))?.sectionId, section.id);
    },
  );

  test(
    'searches offline and persists bookmarks across database reopen',
    () async {
      await repository.initialize();
      expect(await repository.searchArticles('155'), hasLength(1));
      await repository.addBookmark('article-155');
      await repository.addBookmark('article-155');
      expect(await repository.getBookmarkCount(), 1);
      await database.close();
      database = LocalDatabase(
        factory: databaseFactoryFfi,
        databasePath: path.join(temp.path, 'test.db'),
      );
      repository = ConstitutionRepository(
        database: database,
        assetLoader: () =>
            File('../data/constitution/constitution.json').readAsString(),
      );
      expect((await repository.getBookmarkedArticles()).single.number, 155);
      await repository.removeBookmark('article-155');
      expect(await repository.getBookmarkCount(), 0);
    },
  );

  test(
    'upgrades the Phase 1 version-one placeholder database safely',
    () async {
      final dbPath = path.join(temp.path, 'test.db');
      final legacy = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) async {
            await db.execute(
              'CREATE TABLE legacy_marker (value TEXT NOT NULL)',
            );
            await db.insert('legacy_marker', {'value': 'kept'});
          },
        ),
      );
      await legacy.close();

      final upgraded = await database.database;
      expect(await upgraded.query('sections'), isEmpty);
      expect(await upgraded.query('preamble'), isEmpty);
      expect((await upgraded.query('legacy_marker')).single['value'], 'kept');
    },
  );
}
