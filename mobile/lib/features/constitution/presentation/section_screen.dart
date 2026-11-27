import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../l10n/app_localizations.dart';
import '../data/constitution_providers.dart';
import 'widgets/article_list_tile.dart';

class SectionScreen extends ConsumerWidget {
  const SectionScreen({required this.number, super.key});
  final int number;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.sectionLabel(number))),
      body: ref
          .watch(constitutionSectionProvider(number))
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => EmptyState(
              icon: Icons.error_outline,
              title: strings.readerError,
              description: error.toString(),
              actionLabel: strings.retry,
              onAction: () =>
                  ref.invalidate(constitutionSectionProvider(number)),
            ),
            data: (section) {
              if (section == null) {
                return EmptyState(
                  icon: Icons.search_off,
                  title: strings.articleUnavailable,
                  description: '',
                );
              }
              final repository = ref.watch(constitutionRepositoryProvider);
              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    section.title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FutureBuilder(
                    future: repository.getChaptersForSection(section.id),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Text('${strings.readerError} ${snapshot.error}');
                      }
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final chapters = snapshot.data!;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (chapters.isNotEmpty) ...[
                            Text(
                              strings.chapters,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 8),
                            for (final chapter in chapters)
                              Card(
                                child: ListTile(
                                  title: Text(chapter.title),
                                  subtitle: Text(
                                    strings.chapterCountLabel(
                                      chapter.articleCount,
                                    ),
                                  ),
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: () => context.push(
                                    '/constitution/chapter/${Uri.encodeComponent(chapter.id)}',
                                  ),
                                ),
                              ),
                            const SizedBox(height: 18),
                          ],
                          if (number == 6)
                            Text(
                              strings.sectionArticles,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          FutureBuilder(
                            future: repository.getDirectArticlesForSection(
                              section.id,
                            ),
                            builder: (context, articlesSnapshot) {
                              if (articlesSnapshot.hasError) {
                                return Text(
                                  '${strings.readerError} ${articlesSnapshot.error}',
                                );
                              }
                              if (!articlesSnapshot.hasData) {
                                return const Center(
                                  child: CircularProgressIndicator(),
                                );
                              }
                              final articles = articlesSnapshot.data!;
                              return Column(
                                children: [
                                  for (final article in articles)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: ArticleListTile(
                                        number: article.number,
                                        title:
                                            article.title ??
                                            article.originalHeading,
                                        onTap: () => context.push(
                                          '/article/${article.number}',
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                        ],
                      );
                    },
                  ),
                ],
              );
            },
          ),
    );
  }
}

class ChapterScreen extends ConsumerWidget {
  const ChapterScreen({required this.chapterId, super.key});
  final String chapterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.chapters)),
      body: ref
          .watch(constitutionChapterProvider(chapterId))
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) =>
                Center(child: Text('${strings.readerError} $error')),
            data: (chapter) {
              if (chapter == null) {
                return EmptyState(
                  icon: Icons.search_off,
                  title: strings.articleUnavailable,
                  description: '',
                );
              }
              return FutureBuilder(
                future: ref
                    .read(constitutionRepositoryProvider)
                    .getArticlesForChapter(chapterId),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Text('${strings.readerError} ${snapshot.error}'),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  return ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Text(
                        chapter.originalHeading,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 16),
                      for (final article in snapshot.data!)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: ArticleListTile(
                            number: article.number,
                            title: article.title ?? article.originalHeading,
                            onTap: () =>
                                context.push('/article/${article.number}'),
                          ),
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
