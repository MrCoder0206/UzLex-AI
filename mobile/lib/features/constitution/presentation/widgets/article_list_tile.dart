import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/app_card.dart';
import '../../../../l10n/app_localizations.dart';

/// Reusable presentation component; it is shown only after official data is connected.
class ArticleListTile extends StatelessWidget {
  const ArticleListTile({
    required this.number,
    required this.title,
    required this.onTap,
    super.key,
    this.isBookmarked = false,
    this.onBookmark,
  });

  final int number;
  final String title;
  final VoidCallback onTap;
  final bool isBookmarked;
  final VoidCallback? onBookmark;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: .09),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              '$number',
              style: TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
          IconButton(
            tooltip: AppLocalizations.of(context).bookmark,
            onPressed: onBookmark,
            icon: Icon(
              isBookmarked
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              color: isBookmarked ? scheme.primary : scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
