import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/theme.dart';
import 'ui/screens/player_detail_screen.dart';
import 'ui/screens/players_screen.dart';
import 'ui/screens/record_match_screen.dart';
import 'ui/screens/standings_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: ChessEloApp()));
}

final _router = GoRouter(
  initialLocation: '/standings',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => _AppShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(path: '/standings', builder: (_, __) => const StandingsScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/record-match', builder: (_, __) => const RecordMatchScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/players', builder: (_, __) => const PlayersScreen()),
        ]),
      ],
    ),
    GoRoute(
      path: '/players/:id',
      builder: (_, state) => PlayerDetailScreen(
        playerId: int.parse(state.pathParameters['id']!),
      ),
    ),
  ],
);

class ChessEloApp extends StatelessWidget {
  const ChessEloApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Rating Elo Klub Catur',
      debugShowCheckedModeBanner: false,
      theme: buildChessTheme(),
      routerConfig: _router,
    );
  }
}

class _AppShell extends StatelessWidget {
  const _AppShell({required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) => shell.goBranch(i),
        destinations: const [
          NavigationDestination(
            key: Key('nav_standings'),
            icon: Icon(Icons.emoji_events_outlined),
            selectedIcon: Icon(Icons.emoji_events),
            label: 'Klasemen',
          ),
          NavigationDestination(
            key: Key('nav_record_match'),
            icon: Icon(Icons.add_circle_outline),
            selectedIcon: Icon(Icons.add_circle),
            label: 'Catat Laga',
          ),
          NavigationDestination(
            key: Key('nav_players'),
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Pemain',
          ),
        ],
      ),
    );
  }
}
