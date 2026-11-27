import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../l10n/app_localizations.dart';
import '../application/chat_messages.dart';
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

  void _send([String? suggestion]) {
    final text = (suggestion ?? _inputController.text).trim();
    if (text.isEmpty) return;

    ref.read(chatMessagesProvider.notifier).add(text);
    _inputController.clear();
    _inputFocusNode.unfocus();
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

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final messages = ref.watch(chatMessagesProvider);
    final controller = ref.read(chatMessagesProvider.notifier);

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
                    if (messages.isEmpty) ...[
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
                            tooltip: strings.clearChat,
                            onPressed: () =>
                                _confirmClear(context, controller, strings),
                            icon: const Icon(Icons.delete_sweep_outlined),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      for (final message in messages)
                        ChatMessageBubble(message: message),
                      const SizedBox(height: 14),
                      _IntegrationNotice(strings: strings),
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
          onSend: _send,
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
                    strings.chatLocalNotice,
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

class _IntegrationNotice extends StatelessWidget {
  const _IntegrationNotice({required this.strings});

  final AppLocalizations strings;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      backgroundColor: Theme.of(
        context,
      ).colorScheme.primaryContainer.withValues(alpha: .55),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.hourglass_top_rounded,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              strings.chatLocalNotice,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageComposer extends StatelessWidget {
  const _MessageComposer({
    required this.controller,
    required this.focusNode,
    required this.strings,
    required this.onSend,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final AppLocalizations strings;
  final ValueChanged<String> onSend;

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
              onPressed: () => onSend(controller.text),
              style: FilledButton.styleFrom(
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(17),
                ),
              ),
              child: const Icon(Icons.arrow_upward_rounded),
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
