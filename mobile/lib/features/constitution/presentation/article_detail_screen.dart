import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/app_card.dart';
import '../../../l10n/app_localizations.dart';

class ArticleDetailScreen extends StatefulWidget {
  const ArticleDetailScreen({required this.number, super.key});

  final int number;

  @override
  State<ArticleDetailScreen> createState() => _ArticleDetailScreenState();
}

class _ArticleDetailScreenState extends State<ArticleDetailScreen> {
  double _fontSize = 17;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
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
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: .09),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    strings.articleSection,
                    style: TextStyle(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  strings.articleTitle(widget.number),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  strings.articleChapter,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 22),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(alpha: .5),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    strings.articleDataUnavailable,
                    style: TextStyle(fontSize: _fontSize, height: 1.55),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(strings.featureUnavailable)),
              ),
            icon: const Icon(Icons.auto_awesome_rounded),
            label: Text(strings.explainWithAi),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: null,
            icon: const Icon(Icons.bookmark_border_rounded),
            label: Text(strings.bookmark),
          ),
        ],
      ),
    );
  }
}
