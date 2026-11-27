import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../l10n/app_localizations.dart';

class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
                _SavedEmptyState(
                  icon: Icons.bookmark_border_rounded,
                  title: strings.savedEmptyTitle,
                  description: strings.savedArticlesEmpty,
                ),
                _SavedEmptyState(
                  icon: Icons.auto_awesome_outlined,
                  title: strings.savedEmptyTitle,
                  description: strings.savedAnswersEmpty,
                ),
                _SavedEmptyState(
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
              strings.temporaryState,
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

class _SavedEmptyState extends StatelessWidget {
  const _SavedEmptyState({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return EmptyState(icon: icon, title: title, description: description);
  }
}
