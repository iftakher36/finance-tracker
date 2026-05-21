import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Wide: [NavigationRail] + content. Narrow: full-width body (dashboard only).
final class AdaptiveSpendNavigationShell extends StatelessWidget {
  const AdaptiveSpendNavigationShell({super.key, required this.child});

  final Widget child;

  static const double _breakpoint = 900;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= _breakpoint;

    const destinations = [
      NavigationRailDestination(
        icon: Icon(Icons.dashboard_customize_outlined),
        label: Text('Home'),
      ),
    ];

    if (wide) {
      return Scaffold(
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NavigationRail(
              selectedIndex: 0,
              onDestinationSelected: (_) => context.go('/'),
              extended: MediaQuery.sizeOf(context).width >= 1200,
              labelType:
                  MediaQuery.sizeOf(context).width >= 1200
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.all,
              destinations: destinations,
              minWidth: MediaQuery.sizeOf(context).width >= 1200 ? 88 : 72,
              minExtendedWidth: 198,
              leading: Padding(
                padding: const EdgeInsets.only(bottom: 8, top: 10),
                child: Icon(Icons.savings_rounded, color: Theme.of(context).colorScheme.primary),
              ),
            ),
            const VerticalDivider(width: 1, thickness: 1),
            Expanded(child: child),
          ],
        ),
      );
    }

    return Scaffold(body: child);
  }
}
