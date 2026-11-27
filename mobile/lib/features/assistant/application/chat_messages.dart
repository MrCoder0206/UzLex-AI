import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/chat_message.dart';

class ChatMessagesController extends Notifier<List<ChatMessage>> {
  @override
  List<ChatMessage> build() => const [];

  void add(String text) {
    state = [...state, ChatMessage(text: text, createdAt: DateTime.now())];
  }

  void clear() {
    state = const [];
  }
}

final chatMessagesProvider =
    NotifierProvider<ChatMessagesController, List<ChatMessage>>(
      ChatMessagesController.new,
    );
