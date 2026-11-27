import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/search_field.dart';
import '../../../l10n/app_localizations.dart';
import '../data/constitution_providers.dart';
import 'widgets/article_list_tile.dart';
import 'widgets/section_list_tile.dart';

class ConstitutionScreen extends ConsumerStatefulWidget {
  const ConstitutionScreen({super.key});

  @override
  ConsumerState<ConstitutionScreen> createState() => _ConstitutionScreenState();
}

class _ConstitutionScreenState extends ConsumerState<ConstitutionScreen> {
  final _controller = TextEditingController();
  Timer? _timer;
  String _query = '';

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _changed(String value) {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _query = value.trim());
    });
  }

  void _submit(String value) {
    _timer?.cancel();
    final number = int.tryParse(value.trim());
    if (number != null && number > 0 && number <= 155) {
      context.push('/article/$number');
      return;
    }
    setState(() => _query = value.trim());
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final home = ref.watch(constitutionHomeProvider);
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          sliver: SliverList.list(
            children: [
              Text(
                strings.constitution,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              SearchField(
                controller: _controller,
                hintText: strings.constitutionSearchHint,
                onChanged: _changed,
                onSubmitted: _submit,
              ),
              const SizedBox(height: 16),
              home.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (error, _) => EmptyState(
                  icon: Icons.error_outline,
                  title: strings.readerError,
                  description: error.toString(),
                  actionLabel: strings.retry,
                  onAction: () => ref.invalidate(constitutionHomeProvider),
                ),
                data: (data) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              data.title,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${data.sections.length} ${strings.sectionsCount} · ${data.chaptersCount} ${strings.chaptersCount} · ${data.articlesCount} ${strings.articlesCount}',
                            ),
                            const SizedBox(height: 12),
                            Text(
                              data.preambleHeading,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              data.preamble,
                              maxLines: 5,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (_query.isNotEmpty) ...[
                      Text(
                        strings.search,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      _SearchResults(query: _query),
                    ] else ...[
                      Text(
                        strings.sections,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 10),
                      for (final section in data.sections) ...[
                        SectionListTile(
                          title: section.title,
                          subtitle:
                              '${section.chapterCount} ${strings.chaptersCount} · ${section.articleCount} ${strings.articlesCount}',
                          onTap: () => context.push(
                            '/constitution/section/${section.number}',
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SearchResults extends ConsumerWidget {
  const _SearchResults({required this.query});
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    return ref
        .watch(constitutionSearchProvider(query))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Text('${strings.readerError} $error'),
          data: (results) => results.isEmpty
              ? EmptyState(
                  icon: Icons.search_off,
                  title: strings.noSearchResults,
                  description: strings.searchPrompt,
                )
              : Column(
                  children: [
                    for (final result in results)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ArticleListTile(
                          number: result.article.number,
                          title: result.article.title ?? result.preview,
                          onTap: () =>
                              context.push('/article/${result.article.number}'),
                        ),
                      ),
                  ],
                ),
        );
  }
}
