import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/app_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/answer_source.dart';

/// Displays a source supplied by a future retrieval response.
class SourceReferenceCard extends StatelessWidget {
  const SourceReferenceCard({
    required this.source,
    required this.onTap,
    super.key,
  });

  final AnswerSource source;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.menu_book_rounded, color: scheme.primary, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  strings.articleTitle(source.articleNumber),
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              Icon(
                Icons.open_in_new_rounded,
                size: 17,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            source.title,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            '${source.section} · ${source.chapter}',
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          Text(
            source.excerpt,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4),
          ),
        ],
      ),
    );
  }
}
