import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

final router = GoRouter(
  routes: [
    // Placeholder until the M1 screens land.
    GoRoute(
      path: '/',
      builder: (_, _) => const Scaffold(body: Center(child: Text('টিয়া'))),
    ),
  ],
);
