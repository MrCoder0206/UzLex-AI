import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uzlex_ai/core/errors/app_exception.dart';
import 'package:uzlex_ai/features/assistant/application/chat_messages.dart';
import 'package:uzlex_ai/features/assistant/data/assistant_repository.dart';
import 'package:uzlex_ai/features/assistant/domain/answer_source.dart';
import 'package:uzlex_ai/features/assistant/domain/chat_message.dart';
import 'package:uzlex_ai/features/assistant/domain/chat_models.dart';

class _FakeAssistantRepository implements AssistantRepository {
  Future<ChatResponse> Function(ChatRequest request)? onSend;
  int callCount = 0;

  @override
  Future<ChatResponse> sendMessage(ChatRequest request) {
    callCount++;
    return onSend!(request);
  }
}

void main() {
  test('manages initial, sending, duplicate prevention and success', () async {
    final completer = Completer<ChatResponse>();
    final fakeRepo = _FakeAssistantRepository()
      ..onSend = (_) => completer.future;

    final container = ProviderContainer(
      overrides: [assistantRepositoryProvider.overrideWithValue(fakeRepo)],
    );
    addTearDown(container.dispose);

    expect(container.read(chatMessagesProvider).messages, isEmpty);
    expect(container.read(chatMessagesProvider).isSending, isFalse);

    // Ignores empty/whitespace
    await container.read(chatMessagesProvider.notifier).sendMessage('   ');
    expect(fakeRepo.callCount, 0);

    // Start sending
    final future = container
        .read(chatMessagesProvider.notifier)
        .sendMessage('25-modda nima?', language: 'uz');

    expect(container.read(chatMessagesProvider).isSending, isTrue);
    expect(container.read(chatMessagesProvider).messages, hasLength(1));

    // Duplicate send while in-flight is ignored
    await container
        .read(chatMessagesProvider.notifier)
        .sendMessage('Another question');
    expect(fakeRepo.callCount, 1);

    completer.complete(
      const ChatResponse(
        conversationId: 'conv-1',
        answer: 'Yashash huquqi haqida.',
        sources: [
          AnswerSource(
            articleNumber: 25,
            articleId: 'article-025',
            title: '25-modda.',
            section: 'II BOʻLIM',
            chapter: 'VII BOB',
            excerpt: 'Yashash huquqi...',
          ),
        ],
        confidence: 0.9,
        model: 'gemini-3.5-flash-lite',
        requestId: 'req-1',
      ),
    );
    await future;

    final state = container.read(chatMessagesProvider);
    expect(state.isSending, isFalse);
    expect(state.conversationId, 'conv-1');
    expect(state.messages, hasLength(2));
    expect(state.messages[0].role, ChatRole.user);
    expect(state.messages[1].role, ChatRole.assistant);
    expect(state.messages[1].sources.single.articleNumber, 25);
  });

  test('error state and retryLast do not duplicate user message', () async {
    var shouldFail = true;
    final fakeRepo = _FakeAssistantRepository()
      ..onSend = (req) async {
        if (shouldFail) {
          throw const AppException('Network error', type: AppErrorType.network);
        }
        return const ChatResponse(
          conversationId: 'conv-2',
          answer: 'Javob keldi.',
          sources: [],
          model: 'gemini-3.5-flash-lite',
          requestId: 'req-2',
        );
      };

    final container = ProviderContainer(
      overrides: [assistantRepositoryProvider.overrideWithValue(fakeRepo)],
    );
    addTearDown(container.dispose);

    await container
        .read(chatMessagesProvider.notifier)
        .sendMessage('Test savol');

    var state = container.read(chatMessagesProvider);
    expect(state.isSending, isFalse);
    expect(state.error?.type, AppErrorType.network);
    expect(state.canRetry, isTrue);
    expect(state.messages, hasLength(1));

    shouldFail = false;
    await container.read(chatMessagesProvider.notifier).retryLast();

    state = container.read(chatMessagesProvider);
    expect(state.error, isNull);
    expect(state.canRetry, isFalse);
    expect(state.messages, hasLength(2));
    expect(state.messages[0].role, ChatRole.user);
    expect(state.messages[1].role, ChatRole.assistant);
  });
}
