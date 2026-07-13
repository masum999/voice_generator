import 'package:go_router/go_router.dart';

import 'screens/dashboard_screen.dart';
import 'screens/generate_screen.dart';
import 'screens/history_screen.dart';
import 'screens/model_manager_screen.dart';
import 'screens/player_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/voice_manager_screen.dart';

final router = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (context, state) => const DashboardScreen()),
    GoRoute(path: '/generate', builder: (context, state) => const GenerateScreen()),
    GoRoute(path: '/voices', builder: (context, state) => const VoiceManagerScreen()),
    GoRoute(path: '/history', builder: (context, state) => const HistoryScreen()),
    GoRoute(path: '/models', builder: (context, state) => const ModelManagerScreen()),
    GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen()),
    GoRoute(
      path: '/player/:id',
      builder: (_, state) => PlayerScreen(resultId: state.pathParameters['id']!),
    ),
  ],
);
