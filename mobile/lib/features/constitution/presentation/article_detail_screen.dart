import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../l10n/app_localizations.dart';
import '../data/constitution_providers.dart';

class ArticleDetailScreen extends ConsumerStatefulWidget {
  const ArticleDetailScreen({required this.number, super.key});
  final int number;

  @override
  ConsumerState<ArticleDetailScreen> createState() =>
      _ArticleDetailScreenState();
}

class _ArticleDetailScreenState extends ConsumerState<ArticleDetailScreen> {
  double _fontSize = 17;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final repository = ref.watch(constitutionRepositoryProvider);
    final articleValue = ref.watch(constitutionArticleProvider(widget.number));
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.articleTitle(widget.number)),
        actions: [
          IconButton(
            tooltip: strings.fontSmaller,
            onPressed: () =>
                setState(() => _fontSize = (_fontSize - 1).clamp(14, 24)),
            icon: const Icon(Icons.text_decrease_rounded),
          ),
          IconButton(
            tooltip: strings.fontLarger,
            onPressed: () =>
                setState(() => _fontSize = (_fontSize + 1).clamp(14, 24)),
            icon: const Icon(Icons.text_increase_rounded),
          ),
        ],
      ),
      body: articleValue.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline,
          title: strings.readerError,
          description: error.toString(),
          actionLabel: strings.retry,
          onAction: () =>
              ref.invalidate(constitutionArticleProvider(widget.number)),
        ),
        data: (article) {
          if (article == null) {
            return EmptyState(
              icon: Icons.search_off,
              title: strings.articleUnavailable,
              description: '',
            );
          }
          return FutureBuilder<bool>(
            future: repository.isBookmarked(article.id),
            builder: (context, bookmarkSnapshot) {
              final saved = bookmarkSnapshot.data ?? false;
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            article.sectionTitle,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                          ),
                          if (article.chapterTitle != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              article.chapterTitle!,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                          const SizedBox(height: 16),
                          Text(
                            article.title ?? article.originalHeading,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 18),
                          SelectableText(
                            article.content,
                            style: TextStyle(fontSize: _fontSize, height: 1.6),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed:
                        bookmarkSnapshot.connectionState ==
                            ConnectionState.waiting
                        ? null
                        : () async {
                            if (saved) {
                              await repository.removeBookmark(article.id);
                            } else {
                              await repository.addBookmark(article.id);
                            }
                            ref.invalidate(savedArticlesProvider);
                            setState(() {});
                          },
                    icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
                    label: Text(
                      saved ? strings.removeBookmark : strings.bookmark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: widget.number > 1
                              ? () => context.pushReplacement(
                                  '/article/${widget.number - 1}',
                                )
                              : null,
                          icon: const Icon(Icons.chevron_left),
                          label: Text(strings.previousArticle),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: widget.number < 155
                              ? () => context.pushReplacement(
                                  '/article/${widget.number + 1}',
                                )
                              : null,
                          icon: const Icon(Icons.chevron_right),
                          label: Text(strings.nextArticle),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
