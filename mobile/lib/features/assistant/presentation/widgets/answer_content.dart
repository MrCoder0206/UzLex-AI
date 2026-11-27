import 'package:material_ui/material_ui.dart';

import '../../domain/answer_source.dart';
import 'source_reference_card.dart';

/// Reusable renderer for structured answer text and backend-provided sources.
/// The current Phase 2 UI does not create or populate legal answers.
class AnswerContent extends StatelessWidget {
  const AnswerContent({
    required this.paragraphs,
    required this.bulletPoints,
    required this.sources,
    required this.onSourceTap,
    super.key,
    this.heading,
  });

  final String? heading;
  final List<String> paragraphs;
  final List<String> bulletPoints;
  final List<AnswerSource> sources;
  final ValueChanged<AnswerSource> onSourceTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (heading != null) ...[
          Text(heading!, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
        ],
        for (final paragraph in paragraphs) ...[
          Text(
            paragraph,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(height: 1.5),
          ),
          const SizedBox(height: 8),
        ],
        if (bulletPoints.isNotEmpty) ...[
          for (final point in bulletPoints)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 8, right: 9),
                    child: Icon(Icons.circle, size: 6),
                  ),
                  Expanded(
                    child: Text(
                      point,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
        ],
        if (sources.isNotEmpty) ...[
          const SizedBox(height: 10),
          for (final source in sources) ...[
            SourceReferenceCard(
              source: source,
              onTap: () => onSourceTap(source),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }
}
