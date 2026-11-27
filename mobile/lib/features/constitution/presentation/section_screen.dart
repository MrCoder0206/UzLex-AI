import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../l10n/app_localizations.dart';

class SectionScreen extends StatelessWidget {
  const SectionScreen({required this.number, super.key});

  final int number;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.sectionLabel(number))),
      body: SafeArea(
        child: EmptyState(
          icon: Icons.account_tree_outlined,
          title: strings.sectionLabel(number),
          description: strings.constitutionDataUnavailable,
        ),
      ),
    );
  }
}
