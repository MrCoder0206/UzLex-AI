import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/app_header.dart';
import '../../l10n/app_localizations.dart';

class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final destinations = [
      (
        Icons.auto_awesome_rounded,
        Icons.auto_awesome_outlined,
        strings.assistant,
      ),
      (Icons.menu_book_rounded, Icons.menu_book_outlined, strings.constitution),
      (Icons.bookmark_rounded, Icons.bookmark_border_rounded, strings.saved),
      (Icons.tune_rounded, Icons.tune_outlined, strings.settings),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const AppHeader(),
            Expanded(child: navigationShell),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: [
          for (final destination in destinations)
            NavigationDestination(
              icon: Icon(destination.$2),
              selectedIcon: Icon(destination.$1),
              label: destination.$3,
            ),
        ],
      ),
    );
  }
}
