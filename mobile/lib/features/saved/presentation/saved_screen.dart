import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../l10n/app_localizations.dart';
import '../../assistant/application/chat_messages.dart';
import '../../assistant/domain/answer_source.dart';
import '../../constitution/data/constitution_providers.dart';
import '../../constitution/presentation/widgets/article_list_tile.dart';
import '../data/saved_local_repository.dart';
import '../domain/conversation_record.dart';
import '../domain/saved_answer.dart';

class SavedScreen extends ConsumerWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    return DefaultTabController(
      length: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            child: Text(
              strings.savedTitle,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            tabs: [
              Tab(
                icon: const Icon(Icons.menu_book_outlined),
                text: strings.savedArticles,
              ),
              Tab(
                icon: const Icon(Icons.auto_awesome_outlined),
                text: strings.savedAnswers,
              ),
              Tab(
                icon: const Icon(Icons.forum_outlined),
                text: strings.history,
              ),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                // ── Tab 1: Bookmarked Articles ──
                _BookmarkedArticlesTab(strings: strings),
                // ── Tab 2: Saved AI Answers ──
                _SavedAnswersTab(strings: strings),
                // ── Tab 3: Conversations ──
                _ConversationsTab(strings: strings),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Text(
              strings.savedPersistently,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tab 1 — Bookmarked Articles (unchanged logic, extracted to widget)
// ─────────────────────────────────────────────────────────────────────────────

class _BookmarkedArticlesTab extends ConsumerWidget {
  const _BookmarkedArticlesTab({required this.strings});

  final AppLocalizations strings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(savedArticlesProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => EmptyState(
            icon: Icons.error_outline,
            title: strings.readerError,
            description: error.toString(),
            actionLabel: strings.retry,
            onAction: () => ref.invalidate(savedArticlesProvider),
          ),
          data: (articles) => articles.isEmpty
              ? EmptyState(
                  icon: Icons.bookmark_border,
                  title: strings.savedEmptyTitle,
                  description: strings.savedArticlesEmpty,
                )
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    for (final article in articles)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ArticleListTile(
                          number: article.number,
                          title: article.title ?? article.originalHeading,
                          isBookmarked: true,
                          onTap: () =>
                              context.push('/article/${article.number}'),
                          onBookmark: () async {
                            await ref
                                .read(constitutionRepositoryProvider)
                                .removeBookmark(article.id);
                            ref.invalidate(savedArticlesProvider);
                          },
                        ),
                      ),
                  ],
                ),
        );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tab 2 — Saved AI Answers
// ─────────────────────────────────────────────────────────────────────────────

class _SavedAnswersTab extends ConsumerWidget {
  const _SavedAnswersTab({required this.strings});

  final AppLocalizations strings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(savedAnswersProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => EmptyState(
            icon: Icons.error_outline,
            title: strings.readerError,
            description: error.toString(),
            actionLabel: strings.retry,
            onAction: () => ref.invalidate(savedAnswersProvider),
          ),
          data: (answers) => answers.isEmpty
              ? EmptyState(
                  icon: Icons.auto_awesome_outlined,
                  title: strings.savedEmptyTitle,
                  description: strings.savedAnswersEmpty,
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: answers.length,
                  itemBuilder: (context, index) => _SavedAnswerTile(
                    answer: answers[index],
                    strings: strings,
                    onDelete: () async {
                      await ref
                          .read(savedLocalRepositoryProvider)
                          .deleteSavedAnswer(answers[index].id);
                      ref.invalidate(savedAnswersProvider);
                    },
                  ),
                ),
        );
  }
}

class _SavedAnswerTile extends StatefulWidget {
  const _SavedAnswerTile({
    required this.answer,
    required this.strings,
    required this.onDelete,
  });

  final SavedAnswer answer;
  final AppLocalizations strings;
  final VoidCallback onDelete;

  @override
  State<_SavedAnswerTile> createState() => _SavedAnswerTileState();
}

class _SavedAnswerTileState extends State<_SavedAnswerTile> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final answer = widget.answer;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: () => setState(() => _expanded = !_expanded),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Question
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.help_outline_rounded,
                    size: 18,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      answer.question,
                      maxLines: _expanded ? 10 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Answer preview or full text
              Text(
                answer.answer,
                maxLines: _expanded ? 100 : 3,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),

              // Sources (when expanded)
              if (_expanded && answer.sources.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: answer.sources
                      .map(
                        (s) => _SourceChip(
                          source: s,
                          label: widget.strings.articleTitle(s.articleNumber),
                        ),
                      )
                      .toList(),
                ),
              ],

              const SizedBox(height: 10),

              // Footer: date + delete
              Row(
                children: [
                  Icon(
                    Icons.access_time_rounded,
                    size: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _formatDate(answer.createdAt),
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (answer.sources.isNotEmpty) ...[
                    const SizedBox(width: 12),
                    Icon(
                      Icons.source_outlined,
                      size: 14,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${answer.sources.length}',
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const Spacer(),
                  IconButton(
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 20,
                      color: scheme.error,
                    ),
                    tooltip: widget.strings.deleteSavedAnswer,
                    onPressed: widget.onDelete,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SourceChip extends StatelessWidget {
  const _SourceChip({required this.source, required this.label});

  final AnswerSource source;
  final String label;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      avatar: const Icon(Icons.article_outlined, size: 14),
      label: Text(label, style: Theme.of(context).textTheme.labelSmall),
      onPressed: (source.articleNumber >= 1 && source.articleNumber <= 155)
          ? () => context.push('/article/${source.articleNumber}')
          : null,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tab 3 — Conversations
// ─────────────────────────────────────────────────────────────────────────────

class _ConversationsTab extends ConsumerWidget {
  const _ConversationsTab({required this.strings});

  final AppLocalizations strings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(conversationsProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => EmptyState(
            icon: Icons.error_outline,
            title: strings.readerError,
            description: error.toString(),
            actionLabel: strings.retry,
            onAction: () => ref.invalidate(conversationsProvider),
          ),
          data: (conversations) => conversations.isEmpty
              ? EmptyState(
                  icon: Icons.forum_outlined,
                  title: strings.savedEmptyTitle,
                  description: strings.historyEmpty,
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: conversations.length,
                  itemBuilder: (context, index) => _ConversationTile(
                    conversation: conversations[index],
                    strings: strings,
                    onTap: () {
                      ref
                          .read(chatMessagesProvider.notifier)
                          .loadConversation(conversations[index].id);
                      // Navigate to Assistant tab (index 0 in shell)
                      final shell = StatefulNavigationShell.of(context);
                      shell.goBranch(0);
                    },
                    onDelete: () => _confirmDelete(
                      context,
                      ref,
                      conversations[index],
                      strings,
                    ),
                  ),
                ),
        );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    ConversationRecord conversation,
    AppLocalizations strings,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.deleteConversationTitle),
        content: Text(strings.deleteConversationBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(strings.deleteConversation),
          ),
        ],
      ),
    );
    if (shouldDelete == true) {
      await ref
          .read(savedLocalRepositoryProvider)
          .deleteConversation(conversation.id);
      ref.invalidate(conversationsProvider);
    }
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    required this.conversation,
    required this.strings,
    required this.onTap,
    required this.onDelete,
  });

  final ConversationRecord conversation;
  final AppLocalizations strings;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 20,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      conversation.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    if (conversation.lastMessagePreview.isNotEmpty)
                      Text(
                        conversation.lastMessagePreview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          strings.messageCountLabel(conversation.messageCount),
                          style: textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          _formatDate(conversation.updatedAt),
                          style: textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: scheme.error,
                ),
                tooltip: strings.deleteConversation,
                onPressed: onDelete,
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────────

String _formatDate(DateTime dt) {
  final now = DateTime.now();
  final d = DateTime(dt.year, dt.month, dt.day);
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = today.subtract(const Duration(days: 1));

  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  final time = '$hh:$mm';

  if (d == today) return time;
  if (d == yesterday) return 'Kecha $time';
  return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year} $time';
}
