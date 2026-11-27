import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

/// Owns the app's persistent local SQLite database and schema migrations.
class LocalDatabase {
  LocalDatabase({
    DatabaseFactory? factory,
    Future<String> Function()? databasesPathProvider,
    String? databasePath,
    this.databaseName = 'uzlex_constitution.db',
  }) : _factory = factory ?? databaseFactory,
       _databasesPathProvider = databasesPathProvider ?? getDatabasesPath,
       _databasePath = databasePath;

  static const schemaVersion = 3;

  final DatabaseFactory _factory;
  final Future<String> Function() _databasesPathProvider;
  final String? _databasePath;
  final String databaseName;
  Future<Database>? _databaseFuture;

  Future<Database> get database => _databaseFuture ??= _open();

  Future<String> get resolvedPath async =>
      _databasePath ?? path.join(await _databasesPathProvider(), databaseName);

  Future<Database> _open() async {
    final databasePath = await resolvedPath;
    return _factory.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async {
          await _createCoreTables(db);
          await _createMetadataTables(db);
          await _createAssistantTables(db);
        },
        onUpgrade: _upgrade,
        onDowngrade: (db, oldVersion, newVersion) async {
          throw StateError(
            'Database downgrade from $oldVersion to $newVersion is unsupported; '
            'existing bookmarks were left untouched.',
          );
        },
      ),
    );
  }

  Future<void> _upgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Phase 1 exposed schema version 1 as a bootstrap placeholder and did
      // not create tables. Handle both that empty database and a populated
      // v1 database without dropping any existing rows.
      if (!await _hasTable(db, 'sections')) {
        await _createCoreTables(db);
      }
      if (!await _hasTable(db, 'preamble')) {
        await _createMetadataTables(db);
      }
    }
    if (oldVersion < 3) {
      await _createAssistantTables(db);
    }
  }

  Future<bool> _hasTable(DatabaseExecutor db, String name) async {
    final rows = await db.rawQuery(
      "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ? LIMIT 1",
      [name],
    );
    return rows.isNotEmpty;
  }

  Future<void> _createCoreTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE sections (
        id TEXT PRIMARY KEY,
        number INTEGER NOT NULL UNIQUE,
        original_number TEXT NOT NULL,
        title TEXT NOT NULL,
        original_heading TEXT NOT NULL,
        order_index INTEGER NOT NULL UNIQUE
      )
    ''');
    await db.execute('''
      CREATE TABLE chapters (
        id TEXT PRIMARY KEY,
        section_id TEXT NOT NULL,
        number TEXT NOT NULL,
        title TEXT NOT NULL,
        original_heading TEXT NOT NULL,
        order_index INTEGER NOT NULL,
        source_start_line INTEGER NOT NULL,
        source_end_line INTEGER NOT NULL,
        FOREIGN KEY (section_id) REFERENCES sections(id) ON DELETE CASCADE,
        UNIQUE (id, section_id),
        UNIQUE (section_id, order_index)
      )
    ''');
    await db.execute('''
      CREATE TABLE articles (
        id TEXT PRIMARY KEY,
        number INTEGER NOT NULL UNIQUE,
        original_heading TEXT NOT NULL,
        title TEXT,
        content TEXT NOT NULL,
        section_id TEXT NOT NULL,
        chapter_id TEXT,
        order_index INTEGER NOT NULL,
        source_start_line INTEGER NOT NULL,
        source_end_line INTEGER NOT NULL,
        FOREIGN KEY (section_id) REFERENCES sections(id) ON DELETE CASCADE,
        FOREIGN KEY (chapter_id, section_id)
          REFERENCES chapters(id, section_id),
        UNIQUE (section_id, chapter_id, order_index)
      )
    ''');
    await db.execute('''
      CREATE TABLE bookmarks (
        article_id TEXT PRIMARY KEY,
        created_at TEXT NOT NULL,
        FOREIGN KEY (article_id) REFERENCES articles(id) ON DELETE CASCADE
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_chapters_section_order ON chapters(section_id, order_index)',
    );
    await db.execute(
      'CREATE INDEX idx_articles_section_order ON articles(section_id, order_index)',
    );
    await db.execute(
      'CREATE INDEX idx_articles_chapter_order ON articles(chapter_id, order_index)',
    );
    await db.execute('CREATE INDEX idx_articles_number ON articles(number)');
    await db.execute(
      'CREATE INDEX idx_bookmarks_created_at ON bookmarks(created_at)',
    );
  }

  Future<void> _createMetadataTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE preamble (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        original_heading TEXT NOT NULL,
        content TEXT NOT NULL,
        source_start_line INTEGER NOT NULL,
        source_end_line INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE dataset_metadata (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createAssistantTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS saved_answers (
        id TEXT PRIMARY KEY,
        question TEXT NOT NULL,
        answer TEXT NOT NULL,
        sources_json TEXT NOT NULL,
        content_key TEXT NOT NULL UNIQUE,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS conversations (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS messages (
        id TEXT PRIMARY KEY,
        conversation_id TEXT NOT NULL,
        role TEXT NOT NULL,
        text TEXT NOT NULL,
        sources_json TEXT NOT NULL,
        confidence REAL,
        model TEXT,
        request_id TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (conversation_id) REFERENCES conversations(id) ON DELETE CASCADE
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_saved_answers_created_at ON saved_answers(created_at DESC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_conversations_updated_at ON conversations(updated_at DESC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_messages_conv_created ON messages(conversation_id, created_at ASC)',
    );
  }

  Future<void> close() async {
    final future = _databaseFuture;
    _databaseFuture = null;
    if (future != null) await (await future).close();
  }
}
