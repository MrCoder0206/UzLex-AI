import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../saved/data/saved_local_repository.dart';
import '../data/assistant_repository.dart';
import '../domain/chat_message.dart';
import '../domain/chat_models.dart';

class ChatState {
  const ChatState({
    this.messages = const [],
    this.isSending = false,
    this.conversationId,
    this.error,
    this.lastFailedText,
    this.lastFailedLanguage,
    this.lastFailedArticleId,
  });

  final List<ChatMessage> messages;
  final bool isSending;
  final String? conversationId;
  final AppException? error;
  final String? lastFailedText;
  final String? lastFailedLanguage;
  final String? lastFailedArticleId;

  bool get hasMessages => messages.isNotEmpty;
  bool get canRetry => !isSending && error != null && lastFailedText != null;

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? isSending,
    String? conversationId,
    bool clearConversationId = false,
    AppException? error,
    bool clearError = false,
    String? lastFailedText,
    String? lastFailedLanguage,
    String? lastFailedArticleId,
    bool clearLastFailed = false,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      isSending: isSending ?? this.isSending,
      conversationId: clearConversationId
          ? null
          : (conversationId ?? this.conversationId),
      error: clearError ? null : (error ?? this.error),
      lastFailedText: clearLastFailed
          ? null
          : (lastFailedText ?? this.lastFailedText),
      lastFailedLanguage: clearLastFailed
          ? null
          : (lastFailedLanguage ?? this.lastFailedLanguage),
      lastFailedArticleId: clearLastFailed
          ? null
          : (lastFailedArticleId ?? this.lastFailedArticleId),
    );
  }
}

class ChatMessagesController extends Notifier<ChatState> {
  int _counter = 0;

  String _nextId() => '${DateTime.now().microsecondsSinceEpoch}-${_counter++}';

  @override
  ChatState build() => const ChatState();

  Future<void> sendMessage(
    String rawText, {
    String language = 'uz',
    String? selectedArticleId,
  }) async {
    final text = rawText.trim();
    if (text.isEmpty || state.isSending) return;

    final userMessage = ChatMessage(
      id: _nextId(),
      role: ChatRole.user,
      text: text,
      createdAt: DateTime.now(),
    );

    state = state.copyWith(
      messages: [...state.messages, userMessage],
      isSending: true,
      clearError: true,
      clearLastFailed: true,
    );

    await _dispatch(
      text: text,
      language: language,
      selectedArticleId: selectedArticleId,
      pendingUserMessage: userMessage,
    );
  }

  Future<void> retryLast() async {
    final failedText = state.lastFailedText;
    if (state.isSending || failedText == null) return;

    final language = state.lastFailedLanguage ?? 'uz';
    final selectedArticleId = state.lastFailedArticleId;

    state = state.copyWith(isSending: true, clearError: true);

    final pendingUser = state.messages.lastWhere(
      (m) => m.role == ChatRole.user && m.text == failedText,
      orElse: () => ChatMessage(
        id: _nextId(),
        role: ChatRole.user,
        text: failedText,
        createdAt: DateTime.now(),
      ),
    );

    await _dispatch(
      text: failedText,
      language: language,
      selectedArticleId: selectedArticleId,
      pendingUserMessage: pendingUser,
    );
  }

  Future<void> _dispatch({
    required String text,
    required String language,
    String? selectedArticleId,
    required ChatMessage pendingUserMessage,
  }) async {
    final repository = ref.read(assistantRepositoryProvider);
    try {
      final response = await repository.sendMessage(
        ChatRequest(
          message: text,
          conversationId: state.conversationId,
          language: language,
          selectedArticleId: selectedArticleId,
        ),
      );

      final assistantMessage = ChatMessage(
        id: _nextId(),
        role: ChatRole.assistant,
        text: response.answer,
        createdAt: DateTime.now(),
        sources: response.sources,
        confidence: response.confidence,
        model: response.model,
        requestId: response.requestId,
      );

      final resolvedConvId =
          state.conversationId ??
          (response.conversationId.isNotEmpty
              ? response.conversationId
              : 'conv_${DateTime.now().microsecondsSinceEpoch}');

      final updatedMessages = [...state.messages, assistantMessage];

      state = state.copyWith(
        messages: updatedMessages,
        isSending: false,
        conversationId: resolvedConvId,
        clearError: true,
        clearLastFailed: true,
      );

      await _persistExchange(
        conversationId: resolvedConvId,
        title: updatedMessages
            .firstWhere(
              (m) => m.role == ChatRole.user,
              orElse: () => pendingUserMessage,
            )
            .text,
        userMessage: pendingUserMessage,
        assistantMessage: assistantMessage,
      );
    } on AppException catch (e) {
      state = state.copyWith(
        isSending: false,
        error: e,
        lastFailedText: text,
        lastFailedLanguage: language,
        lastFailedArticleId: selectedArticleId,
      );
    } catch (_) {
      state = state.copyWith(
        isSending: false,
        error: const AppException(
          'Unexpected error',
          type: AppErrorType.unknown,
        ),
        lastFailedText: text,
        lastFailedLanguage: language,
        lastFailedArticleId: selectedArticleId,
      );
    }
  }

  Future<void> _persistExchange({
    required String conversationId,
    required String title,
    required ChatMessage userMessage,
    required ChatMessage assistantMessage,
  }) async {
    try {
      final savedRepo = ref.read(savedLocalRepositoryProvider);
      await savedRepo.upsertConversation(
        id: conversationId,
        title: title,
        createdAt: userMessage.createdAt,
        updatedAt: assistantMessage.createdAt,
      );
      await savedRepo.saveMessage(conversationId, userMessage);
      await savedRepo.saveMessage(conversationId, assistantMessage);
      ref.invalidate(conversationsProvider);
    } catch (_) {
      // Safe fallback when SQLite is not initialized (e.g. isolated unit tests).
    }
  }

  Future<void> loadConversation(String conversationId) async {
    try {
      final savedRepo = ref.read(savedLocalRepositoryProvider);
      final messages = await savedRepo.loadConversationMessages(conversationId);
      state = ChatState(messages: messages, conversationId: conversationId);
    } catch (_) {
      // Ignore if DB fails to load
    }
  }

  void startNewConversation() {
    state = const ChatState();
  }

  void clear() {
    state = const ChatState();
  }
}

final chatMessagesProvider =
    NotifierProvider<ChatMessagesController, ChatState>(
      ChatMessagesController.new,
    );
