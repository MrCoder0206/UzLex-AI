import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/database/local_database.dart';
import '../../assistant/domain/answer_source.dart';
import '../../assistant/domain/chat_message.dart';
import '../../constitution/data/constitution_providers.dart';
import '../domain/conversation_record.dart';
import '../domain/saved_answer.dart';

class SaveAnswerResult {
  const SaveAnswerResult({
    required this.savedAnswer,
    required this.alreadySaved,
  });

  final SavedAnswer savedAnswer;
  final bool alreadySaved;
}

class SavedLocalRepository {
  SavedLocalRepository({required LocalDatabase database})
    : _database = database;

  final LocalDatabase _database;

  static String _normalizeKey(String question, String answer) {
    final q = question.trim().replaceAll(RegExp(r'\s+'), ' ');
    final a = answer.trim().replaceAll(RegExp(r'\s+'), ' ');
    return '$q\n$a';
  }

  static String _encodeSources(List<AnswerSource> sources) =>
      jsonEncode(sources.map((s) => s.toJson()).toList(growable: false));

  static List<AnswerSource> _decodeSources(String raw) {
    if (raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(AnswerSource.fromJson)
        .toList(growable: false);
  }

  // ---------------------------------------------------------------------------
  // Saved AI Answers
  // ---------------------------------------------------------------------------

  Future<List<SavedAnswer>> listSavedAnswers() async {
    final db = await _database.database;
    final rows = await db.query('saved_answers', orderBy: 'created_at DESC');
    return rows.map(_rowToSavedAnswer).toList(growable: false);
  }

  Future<bool> isAnswerSaved({
    required String question,
    required String answer,
  }) async {
    final db = await _database.database;
    final key = _normalizeKey(question, answer);
    final rows = await db.query(
      'saved_answers',
      columns: ['id'],
      where: 'content_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<SaveAnswerResult> saveAnswer({
    required String question,
    required String answer,
    required List<AnswerSource> sources,
  }) async {
    final db = await _database.database;
    final key = _normalizeKey(question, answer);

    final existing = await db.query(
      'saved_answers',
      where: 'content_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      return SaveAnswerResult(
        savedAnswer: _rowToSavedAnswer(existing.first),
        alreadySaved: true,
      );
    }

    final now = DateTime.now().toUtc();
    final id = 'ans_${now.microsecondsSinceEpoch}';
    final record = SavedAnswer(
      id: id,
      question: question.trim(),
      answer: answer.trim(),
      sources: List<AnswerSource>.unmodifiable(sources),
      createdAt: now,
    );

    await db.insert('saved_answers', {
      'id': record.id,
      'question': record.question,
      'answer': record.answer,
      'sources_json': _encodeSources(record.sources),
      'content_key': key,
      'created_at': record.createdAt.toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);

    return SaveAnswerResult(savedAnswer: record, alreadySaved: false);
  }

  Future<void> deleteSavedAnswer(String id) async {
    final db = await _database.database;
    await db.delete('saved_answers', where: 'id = ?', whereArgs: [id]);
  }

  SavedAnswer _rowToSavedAnswer(Map<String, Object?> row) {
    return SavedAnswer(
      id: row['id']! as String,
      question: row['question']! as String,
      answer: row['answer']! as String,
      sources: _decodeSources((row['sources_json'] as String?) ?? '[]'),
      createdAt: DateTime.parse(row['created_at']! as String).toLocal(),
    );
  }

  // ---------------------------------------------------------------------------
  // Conversations & Messages
  // ---------------------------------------------------------------------------

  Future<List<ConversationRecord>> listConversations() async {
    final db = await _database.database;
    final rows = await db.rawQuery('''
      SELECT
        c.id,
        c.title,
        c.created_at,
        c.updated_at,
        COUNT(m.id) AS message_count,
        COALESCE(
          (
            SELECT m2.text
            FROM messages m2
            WHERE m2.conversation_id = c.id
            ORDER BY m2.created_at DESC
            LIMIT 1
          ),
          ''
        ) AS last_message_preview
      FROM conversations c
      LEFT JOIN messages m ON m.conversation_id = c.id
      GROUP BY c.id
      ORDER BY c.updated_at DESC
    ''');

    return rows
        .map(
          (row) => ConversationRecord(
            id: row['id']! as String,
            title: row['title']! as String,
            createdAt: DateTime.parse(row['created_at']! as String).toLocal(),
            updatedAt: DateTime.parse(row['updated_at']! as String).toLocal(),
            messageCount: (row['message_count'] as int?) ?? 0,
            lastMessagePreview: (row['last_message_preview'] as String?) ?? '',
          ),
        )
        .toList(growable: false);
  }

  Future<void> upsertConversation({
    required String id,
    required String title,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) async {
    final db = await _database.database;
    final cleanedTitle = title.trim();
    final safeTitle = cleanedTitle.length > 90
        ? '${cleanedTitle.substring(0, 90).trimRight()}…'
        : cleanedTitle;

    final existing = await db.query(
      'conversations',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (existing.isEmpty) {
      await db.insert('conversations', {
        'id': id,
        'title': safeTitle,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
      });
    } else {
      await db.update(
        'conversations',
        {'updated_at': updatedAt.toUtc().toIso8601String()},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
  }

  Future<void> saveMessage(String conversationId, ChatMessage message) async {
    final db = await _database.database;
    await db.insert('messages', {
      'id': message.id,
      'conversation_id': conversationId,
      'role': message.role.name,
      'text': message.text,
      'sources_json': _encodeSources(message.sources),
      'confidence': message.confidence,
      'model': message.model,
      'request_id': message.requestId,
      'created_at': message.createdAt.toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<ChatMessage>> loadConversationMessages(
    String conversationId,
  ) async {
    final db = await _database.database;
    final rows = await db.query(
      'messages',
      where: 'conversation_id = ?',
      whereArgs: [conversationId],
      orderBy: 'created_at ASC',
    );
    return rows
        .map(
          (row) => ChatMessage(
            id: row['id']! as String,
            role: row['role'] == ChatRole.user.name
                ? ChatRole.user
                : ChatRole.assistant,
            text: row['text']! as String,
            createdAt: DateTime.parse(row['created_at']! as String).toLocal(),
            sources: _decodeSources((row['sources_json'] as String?) ?? '[]'),
            confidence: (row['confidence'] as num?)?.toDouble(),
            model: row['model'] as String?,
            requestId: row['request_id'] as String?,
          ),
        )
        .toList(growable: false);
  }

  Future<void> deleteConversation(String conversationId) async {
    final db = await _database.database;
    await db.delete(
      'conversations',
      where: 'id = ?',
      whereArgs: [conversationId],
    );
  }
}

final savedLocalRepositoryProvider = Provider<SavedLocalRepository>(
  (ref) => SavedLocalRepository(database: ref.watch(localDatabaseProvider)),
);

final savedAnswersProvider = FutureProvider<List<SavedAnswer>>(
  (ref) => ref.watch(savedLocalRepositoryProvider).listSavedAnswers(),
);

final conversationsProvider = FutureProvider<List<ConversationRecord>>(
  (ref) => ref.watch(savedLocalRepositoryProvider).listConversations(),
);
