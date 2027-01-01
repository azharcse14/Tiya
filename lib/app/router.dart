import 'package:go_router/go_router.dart';

import '../features/conversation/conversation_screen.dart';
import '../features/feedback/feedback_screen.dart';
import '../features/progress/progress_screen.dart';
import '../features/scenes/scenes_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/setup/setup_screen.dart';
import '../features/shadowing/shadowing_screen.dart';

GoRouter createRouter({required String initialLocation}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(path: '/setup', builder: (_, _) => const SetupScreen()),
    GoRoute(
      path: '/',
      builder: (_, _) => const ScenesScreen(),
      routes: [
        GoRoute(
          path: 'scene/:id',
          builder: (_, s) =>
              ConversationScreen(sceneId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: 'shadowing/:id',
          builder: (_, s) => ShadowingScreen(sceneId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: 'feedback/:id',
          builder: (_, s) =>
              FeedbackScreen(sessionId: int.parse(s.pathParameters['id']!)),
        ),
        GoRoute(path: 'progress', builder: (_, _) => const ProgressScreen()),
        GoRoute(path: 'settings', builder: (_, _) => const SettingsScreen()),
      ],
    ),
  ],
);
