import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/state/app_settings.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../l10n/app_localizations.dart';
import '../../saved/data/saved_local_repository.dart';
import '../application/chat_messages.dart';
import '../domain/answer_source.dart';
import '../domain/chat_message.dart';
import 'widgets/chat_message_bubble.dart';
import 'widgets/prompt_suggestion_chip.dart';

class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _inputController = TextEditingController();
  final _inputFocusNode = FocusNode();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _inputController.dispose();
    _inputFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _send([String? suggestion]) {
    final chatState = ref.read(chatMessagesProvider);
    if (chatState.isSending) return;

    final text = (suggestion ?? _inputController.text).trim();
    if (text.isEmpty) return;

    if (text.length > 2000) {
      final strings = AppLocalizations.of(context);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(strings.questionTooLong)));
      return;
    }

    final language = ref.read(appSettingsProvider).locale.languageCode;
    if (suggestion == null) {
      _inputController.clear();
    }
    _inputFocusNode.unfocus();

    ref
        .read(chatMessagesProvider.notifier)
        .sendMessage(text, language: language);
    _scrollToBottom();
  }

  Future<void> _saveAssistantAnswer(
    List<ChatMessage> messages,
    int assistantIndex,
  ) async {
    final assistantMsg = messages[assistantIndex];
    String question = '';
    for (var i = assistantIndex - 1; i >= 0; i--) {
      if (messages[i].role == ChatRole.user) {
        question = messages[i].text;
        break;
      }
    }
    if (question.isEmpty) {
      question = assistantMsg.text.split('\n').first;
    }

    final result = await ref
        .read(savedLocalRepositoryProvider)
        .saveAnswer(
          question: question,
          answer: assistantMsg.text,
          sources: assistantMsg.sources,
        );
    ref.invalidate(savedAnswersProvider);

    if (!mounted) return;
    final strings = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            result.alreadySaved
                ? strings.answerAlreadySaved
                : strings.answerSaved,
          ),
        ),
      );
  }

  void _openSource(AnswerSource source) {
    if (source.articleNumber < 1 || source.articleNumber > 155) {
      final strings = AppLocalizations.of(context);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(strings.articleUnavailable)));
      return;
    }
    context.push('/article/${source.articleNumber}');
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final chatState = ref.watch(chatMessagesProvider);
    final controller = ref.read(chatMessagesProvider.notifier);

    ref.listen<ChatState>(chatMessagesProvider, (prev, next) {
      if (prev?.messages.length != next.messages.length ||
          prev?.isSending != next.isSending ||
          prev?.error != next.error) {
        _scrollToBottom();
      }
    });

    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            controller: _scrollController,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 20),
                sliver: SliverList.list(
                  children: [
                    if (!chatState.hasMessages && !chatState.isSending) ...[
                      _WelcomePanel(strings: strings),
                      const SizedBox(height: 22),
                      Text(
                        strings.promptsTitle,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 12),
                      PromptSuggestionChip(
                        label: strings.promptRights,
                        icon: Icons.shield_outlined,
                        onPressed: () => _send(strings.promptRights),
                      ),
                      const SizedBox(height: 9),
                      PromptSuggestionChip(
                        label: strings.promptEducation,
                        icon: Icons.school_outlined,
                        onPressed: () => _send(strings.promptEducation),
                      ),
                      const SizedBox(height: 9),
                      PromptSuggestionChip(
                        label: strings.promptDuties,
                        icon: Icons.assignment_outlined,
                        onPressed: () => _send(strings.promptDuties),
                      ),
                      const SizedBox(height: 9),
                      PromptSuggestionChip(
                        label: strings.promptWork,
                        icon: Icons.work_outline_rounded,
                        onPressed: () => _send(strings.promptWork),
                      ),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              strings.assistant,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          IconButton(
                            tooltip: strings.newChat,
                            onPressed: chatState.isSending
                                ? null
                                : controller.startNewConversation,
                            icon: const Icon(Icons.add_comment_outlined),
                          ),
                          IconButton(
                            tooltip: strings.clearChat,
                            onPressed: chatState.isSending
                                ? null
                                : () => _confirmClear(
                                    context,
                                    controller,
                                    strings,
                                  ),
                            icon: const Icon(Icons.delete_sweep_outlined),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      for (var i = 0; i < chatState.messages.length; i++)
                        ChatMessageBubble(
                          message: chatState.messages[i],
                          onSourceTap: _openSource,
                          onSave:
                              chatState.messages[i].role == ChatRole.assistant
                              ? () =>
                                    _saveAssistantAnswer(chatState.messages, i)
                              : null,
                        ),
                      if (chatState.isSending) _LoadingBubble(strings: strings),
                      if (chatState.error != null)
                        _ErrorBanner(
                          error: chatState.error!,
                          strings: strings,
                          onRetry: chatState.canRetry
                              ? controller.retryLast
                              : null,
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        _MessageComposer(
          controller: _inputController,
          focusNode: _inputFocusNode,
          strings: strings,
          isSending: chatState.isSending,
          onSend: () => _send(),
        ),
      ],
    );
  }

  Future<void> _confirmClear(
    BuildContext context,
    ChatMessagesController controller,
    AppLocalizations strings,
  ) async {
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.clearChatTitle),
        content: Text(strings.clearChatBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.clear),
          ),
        ],
      ),
    );
    if (shouldClear == true) controller.clear();
  }
}

class _WelcomePanel extends StatelessWidget {
  const _WelcomePanel({required this.strings});

  final AppLocalizations strings;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0066A4), Color(0xFF123B5D)],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: .17),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const BrandMark(size: 38),
              const SizedBox(width: 10),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .13),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    strings.assistantBadge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            strings.greeting,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            strings.assistantIntro,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: .84),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: .12)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: Colors.white,
                  size: 18,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    strings.chatAiNotice,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: .9),
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingBubble extends StatelessWidget {
  const _LoadingBubble({required this.strings});

  final AppLocalizations strings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
            bottomLeft: Radius.circular(6),
            bottomRight: Radius.circular(20),
          ),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: .5),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2.2),
            ),
            const SizedBox(width: 12),
            Text(
              strings.assistantLoading,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({
    required this.error,
    required this.strings,
    this.onRetry,
  });

  final AppException error;
  final AppLocalizations strings;
  final VoidCallback? onRetry;

  String _resolveMessage() {
    return switch (error.type) {
      AppErrorType.network => strings.errorNetwork,
      AppErrorType.serverUnavailable => strings.errorServerUnavailable,
      AppErrorType.timeout => strings.errorTimeout,
      AppErrorType.validation => strings.errorValidation,
      AppErrorType.rateLimit => strings.errorRateLimit,
      AppErrorType.upstreamError => strings.errorUpstream,
      AppErrorType.serviceNotConfigured => strings.errorNotConfigured,
      AppErrorType.upstreamTimeout => strings.errorUpstreamTimeout,
      AppErrorType.invalidResponse => strings.errorInvalidResponse,
      AppErrorType.unknown => strings.errorUnknown,
    };
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: AppCard(
        backgroundColor: scheme.errorContainer.withValues(alpha: .65),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.error_outline_rounded, color: scheme.error),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    strings.assistantErrorTitle,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: scheme.onErrorContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              _resolveMessage(),
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: scheme.onErrorContainer),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(strings.retry),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MessageComposer extends StatelessWidget {
  const _MessageComposer({
    required this.controller,
    required this.focusNode,
    required this.strings,
    required this.isSending,
    required this.onSend,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final AppLocalizations strings;
  final bool isSending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(
          top: BorderSide(color: colors.outlineVariant.withValues(alpha: .45)),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              enabled: !isSending,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.newline,
              decoration: InputDecoration(
                hintText: strings.chatHint,
                prefixIcon: IconButton(
                  tooltip: strings.voice,
                  onPressed: () => _showVoiceNotice(context, strings),
                  icon: const Icon(Icons.mic_none_rounded),
                ),
                filled: true,
                fillColor: colors.surface,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(width: 9),
          SizedBox(
            height: 52,
            width: 52,
            child: FilledButton(
              onPressed: isSending ? null : onSend,
              style: FilledButton.styleFrom(
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(17),
                ),
              ),
              child: isSending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.arrow_upward_rounded),
            ),
          ),
        ],
      ),
    );
  }

  void _showVoiceNotice(BuildContext context, AppLocalizations strings) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(strings.voiceUnavailable)));
  }
}
