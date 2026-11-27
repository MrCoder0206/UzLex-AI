import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/search_field.dart';
import '../../../l10n/app_localizations.dart';
import 'widgets/section_list_tile.dart';

class ConstitutionScreen extends StatefulWidget {
  const ConstitutionScreen({super.key});

  @override
  State<ConstitutionScreen> createState() => _ConstitutionScreenState();
}

class _ConstitutionScreenState extends State<ConstitutionScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _search(String value) {
    final query = value.trim();
    final number = int.tryParse(query);
    if (number == null) return;
    final strings = AppLocalizations.of(context);
    if (number < 1 || number > 155) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(strings.articleNumberError)));
      return;
    }
    context.push('/article/$number');
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final hasSearch = _query.trim().isNotEmpty;
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          sliver: SliverList.list(
            children: [
              Text(
                strings.constitution,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                strings.constitutionIntro,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              SearchField(
                controller: _searchController,
                hintText: strings.constitutionSearchHint,
                onChanged: (value) => setState(() => _query = value),
                onSubmitted: _search,
              ),
              const SizedBox(height: 16),
              if (hasSearch)
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: EmptyState(
                    icon: Icons.manage_search_rounded,
                    title: strings.search,
                    description: strings.searchUnavailable,
                  ),
                )
              else ...[
                _ConstitutionOverview(strings: strings),
                const SizedBox(height: 23),
                Row(
                  children: [
                    Text(
                      strings.sections,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '06',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (var number = 1; number <= 6; number++) ...[
                  SectionListTile(
                    title: strings.sectionLabel(number),
                    subtitle: strings.sectionTitleUnavailable,
                    onTap: () => context.push('/constitution/section/$number'),
                  ),
                  if (number < 6) const SizedBox(height: 9),
                ],
                const SizedBox(height: 15),
                Text(
                  strings.constitutionDataUnavailable,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ConstitutionOverview extends StatelessWidget {
  const _ConstitutionOverview({required this.strings});

  final AppLocalizations strings;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.primary.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.account_balance_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  strings.constitution,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Icon(
                Icons.verified_outlined,
                color: Color(0xFF1EB53A),
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 17),
          Row(
            children: [
              _CountMetric(value: '6', label: strings.sectionsCount),
              _MetricDivider(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
              _CountMetric(value: '27', label: strings.chaptersCount),
              _MetricDivider(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
              _CountMetric(value: '155', label: strings.articlesCount),
            ],
          ),
        ],
      ),
    );
  }
}

class _CountMetric extends StatelessWidget {
  const _CountMetric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricDivider extends StatelessWidget {
  const _MetricDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 34, color: color);
}
