import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_shell.dart';
import '../../shared/data/demo_store.dart';
import '../../features/dashboard/dashboard_page.dart';
import '../../features/bookings/bookings_page.dart';
import '../../features/customers/customers_page.dart';
import '../../features/employees/team_page.dart';
import '../../features/services/services_page.dart';
import '../../features/reports/reports_page.dart';
import '../../features/settings/settings_page.dart';
import '../../features/super_admin/platform_page.dart';
import 'destinations.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh();
  ref.listen(demoProvider.select((s) => s.role), (_, _) => refresh.update());
  final router = GoRouter(
    initialLocation: '/overview',
    refreshListenable: refresh,
    redirect: (context, state) {
      final allowed = destinations(ref.read(demoProvider).role);
      if (!allowed.any((d) => d.path == state.uri.path)) {
        return allowed.first.path;
      }
      return null;
    },
    routes: [
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(path: state.uri.path, child: child),
        routes: [
          GoRoute(path: '/overview', builder: (_, _) => const DashboardPage()),
          for (final path in ['/bookings', '/jobs', '/my-bookings'])
            GoRoute(
              path: path,
              builder: (_, state) => BookingsPage(
                filter: state.uri.queryParameters['filter'] ?? 'all',
                query: state.uri.queryParameters['q'] ?? '',
              ),
            ),
          GoRoute(path: '/customers', builder: (_, _) => const CustomersPage()),
          GoRoute(path: '/team', builder: (_, _) => const TeamPage()),
          GoRoute(path: '/services', builder: (_, _) => const ServicesPage()),
          GoRoute(path: '/reports', builder: (_, _) => const ReportsPage()),
          GoRoute(path: '/settings', builder: (_, _) => const SettingsPage()),
          GoRoute(path: '/platform', builder: (_, _) => const PlatformPage()),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});

class _RouterRefresh extends ChangeNotifier {
  void update() => notifyListeners();
}
