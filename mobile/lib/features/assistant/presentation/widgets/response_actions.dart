import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';

/// Action row to attach to a future assistant response.
class ResponseActions extends StatelessWidget {
  const ResponseActions({
    required this.onCopy,
    required this.onShare,
    required this.onBookmark,
    super.key,
  });

  final VoidCallback onCopy;
  final VoidCallback onShare;
  final VoidCallback onBookmark;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Wrap(
      spacing: 2,
      children: [
        IconButton(
          tooltip: strings.copy,
          onPressed: onCopy,
          icon: const Icon(Icons.copy_rounded),
        ),
        IconButton(
          tooltip: strings.share,
          onPressed: onShare,
          icon: const Icon(Icons.ios_share_rounded),
        ),
        IconButton(
          tooltip: strings.bookmark,
          onPressed: onBookmark,
          icon: const Icon(Icons.bookmark_add_outlined),
        ),
      ],
    );
  }
}
