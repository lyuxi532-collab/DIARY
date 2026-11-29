import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/archive/presentation/archive_screen.dart';
import '../features/backup/presentation/backup_screen.dart';
import '../features/calendar/presentation/calendar_screen.dart';
import '../features/editor/presentation/editor_screen.dart';
import '../features/journal/presentation/collection_screens.dart';
import '../features/reader/presentation/reader_screen.dart';
import '../features/search/presentation/search_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/settings/presentation/help_screen.dart';
import '../features/showcase/presentation/forui_showcase_screen.dart';
import '../features/today/presentation/day_screen.dart';
import '../features/today/presentation/today_screen.dart';
import '../features/trash/presentation/trash_screen.dart';
import 'app_shell.dart';

/// The single app-wide router (house rule: one GoRouter, identity in path params).
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/today',
    routes: <RouteBase>[
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(path: '/today', builder: (_, _) => const TodayScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/calendar',
                builder: (_, _) => const CalendarScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/entry/:id',
        builder: (context, state) =>
            ReaderScreen(entryId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/entry/:id/edit',
        builder: (context, state) =>
            EditorScreen(entryId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/day/:iso',
        builder: (context, state) =>
            DayScreen(isoDate: state.pathParameters['iso']!),
      ),
      GoRoute(path: '/search', builder: (_, _) => const SearchScreen()),
      GoRoute(path: '/archive', builder: (_, _) => const ArchiveScreen()),
      GoRoute(path: '/trash', builder: (_, _) => const TrashScreen()),
      GoRoute(path: '/favorites', builder: (_, _) => const FavoritesScreen()),
      GoRoute(path: '/tags', builder: (_, _) => const TagsScreen()),
      GoRoute(
        path: '/tag/:id',
        builder: (context, state) =>
            TagDetailScreen(tagId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
      GoRoute(path: '/forui', builder: (_, _) => const ForuiShowcaseScreen()),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      GoRoute(path: '/help', builder: (_, _) => const HelpScreen()),
      GoRoute(path: '/backup', builder: (_, _) => const BackupScreen()),
    ],
    errorBuilder: (context, state) =>
        Scaffold(body: Center(child: Text('404 ${state.uri}'))),
  );
});
