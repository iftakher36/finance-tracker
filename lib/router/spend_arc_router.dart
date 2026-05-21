import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spend_arc/app/adaptive_spend_navigation_shell.dart';
import 'package:spend_arc/presentation/pages/spend_dashboard_page.dart';

abstract final class SpendArcRouterFactory {
  static GoRouter create() {
    return GoRouter(
      initialLocation: '/',
      debugLogDiagnostics: false,
      redirect: _redirectDeepScheme,
      routes: [
        ShellRoute(
          builder: (BuildContext context, GoRouterState state, Widget child) {
            return AdaptiveSpendNavigationShell(child: child);
          },
          routes: [
            GoRoute(
              path: '/',
              name: 'dashboard',
              pageBuilder: (_, __) => const NoTransitionPage<void>(child: SpendDashboardPage()),
            ),
            GoRoute(path: '/insights', redirect: (_, __) => '/'),
            GoRoute(path: '/tx/:id', redirect: (_, __) => '/'),
          ],
        ),
      ],
    );
  }

  static String? _redirectDeepScheme(BuildContext context, GoRouterState state) {
    final uri = state.uri;
    if (uri.scheme != 'spend_arc') {
      return null;
    }

    if (uri.host == 'insights' || uri.pathSegments.contains('insights')) {
      return '/insights';
    }

    if (uri.host == 'home') {
      return '/';
    }

    if (uri.host == 'tx') {
      final segments = uri.pathSegments;
      if (segments.isEmpty) {
        return '/tx/_';
      }
      return '/tx/${segments.first}';
    }

    if (uri.host.isEmpty && uri.pathSegments.isEmpty) {
      return '/';
    }

    return '/';
  }
}
