import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../l10n/app_localizations.dart';
import '../../constitution/data/constitution_providers.dart';
import '../../constitution/presentation/widgets/article_list_tile.dart';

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
                ref
                    .watch(savedArticlesProvider)
                    .when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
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
                                      title:
                                          article.title ??
                                          article.originalHeading,
                                      isBookmarked: true,
                                      onTap: () => context.push(
                                        '/article/${article.number}',
                                      ),
                                      onBookmark: () async {
                                        await ref
                                            .read(
                                              constitutionRepositoryProvider,
                                            )
                                            .removeBookmark(article.id);
                                        ref.invalidate(savedArticlesProvider);
                                      },
                                    ),
                                  ),
                              ],
                            ),
                    ),
                EmptyState(
                  icon: Icons.auto_awesome_outlined,
                  title: strings.savedEmptyTitle,
                  description: strings.savedAnswersEmpty,
                ),
                EmptyState(
                  icon: Icons.forum_outlined,
                  title: strings.savedEmptyTitle,
                  description: strings.historyEmpty,
                ),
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
