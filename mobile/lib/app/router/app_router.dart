import 'package:go_router/go_router.dart';

import '../../features/assistant/presentation/assistant_screen.dart';
import '../../features/constitution/presentation/article_detail_screen.dart';
import '../../features/constitution/presentation/constitution_screen.dart';
import '../../features/constitution/presentation/section_screen.dart';
import '../../features/saved/presentation/saved_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../navigation/app_shell.dart';

final appRouter = GoRouter(
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          AppShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/assistant',
              name: 'assistant',
              builder: (context, state) => const AssistantScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/constitution',
              name: 'constitution',
              builder: (context, state) => const ConstitutionScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/saved',
              name: 'saved',
              builder: (context, state) => const SavedScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/settings',
              name: 'settings',
              builder: (context, state) => const SettingsScreen(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/constitution/section/:number',
      name: 'section',
      builder: (context, state) => SectionScreen(
        number: int.tryParse(state.pathParameters['number'] ?? '') ?? 0,
      ),
    ),
    GoRoute(
      path: '/constitution/chapter/:chapterId',
      name: 'chapter',
      builder: (context, state) =>
          ChapterScreen(chapterId: state.pathParameters['chapterId'] ?? ''),
    ),
    GoRoute(
      path: '/article/:number',
      name: 'article',
      builder: (context, state) => ArticleDetailScreen(
        number: int.tryParse(state.pathParameters['number'] ?? '') ?? 0,
      ),
    ),
  ],
  initialLocation: '/assistant',
);
