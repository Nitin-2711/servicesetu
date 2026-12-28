import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_shell.dart';
import '../../features/bookings/bookings_page.dart';
import '../../features/customers/customers_page.dart';
import '../../features/dashboard/dashboard_page.dart';
import '../../features/employees/team_page.dart';
import '../../features/reports/reports_page.dart';
import '../../features/services/services_page.dart';
import '../../features/settings/settings_page.dart';
import '../../features/super_admin/platform_page.dart';
import '../../shared/data/demo_store.dart';
import 'destinations.dart';

Page<void> _page(BuildContext context, GoRouterState state, Widget child) {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  final desktop = MediaQuery.sizeOf(context).width >= 700;
  final duration = reduceMotion
      ? Duration.zero
      : Duration(milliseconds: desktop ? 190 : 220);
  final wrapped = SingleChildScrollView(
    key: PageStorageKey(state.uri.path),
    padding: EdgeInsets.all(desktop ? 28 : 16),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1500),
        child: child,
      ),
    ),
  );
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: duration,
    reverseTransitionDuration: reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 160),
    child: wrapped,
    transitionsBuilder: (context, animation, secondaryAnimation, pageChild) {
      if (reduceMotion) return pageChild;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      if (desktop) {
        return FadeTransition(
          opacity: curved,
          child: AnimatedBuilder(
            animation: curved,
            child: pageChild,
            builder: (context, c) => Transform.translate(
              offset: Offset(0, (1 - curved.value) * 8),
              child: c,
            ),
          ),
        );
      }
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.04, 0),
            end: Offset.zero,
          ).animate(curved),
          child: pageChild,
        ),
      );
    },
  );
}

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
          GoRoute(
            path: '/overview',
            pageBuilder: (context, state) =>
                _page(context, state, const DashboardPage()),
          ),
          for (final path in ['/bookings', '/jobs', '/my-bookings'])
            GoRoute(
              path: path,
              pageBuilder: (context, state) => _page(
                context,
                state,
                BookingsPage(
                  filter: state.uri.queryParameters['filter'] ?? 'all',
                  query: state.uri.queryParameters['q'] ?? '',
                ),
              ),
            ),
          GoRoute(
            path: '/customers',
            pageBuilder: (context, state) =>
                _page(context, state, const CustomersPage()),
          ),
          GoRoute(
            path: '/team',
            pageBuilder: (context, state) =>
                _page(context, state, const TeamPage()),
          ),
          GoRoute(
            path: '/services',
            pageBuilder: (context, state) =>
                _page(context, state, const ServicesPage()),
          ),
          GoRoute(
            path: '/reports',
            pageBuilder: (context, state) =>
                _page(context, state, const ReportsPage()),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (context, state) =>
                _page(context, state, const SettingsPage()),
          ),
          GoRoute(
            path: '/platform',
            pageBuilder: (context, state) =>
                _page(context, state, const PlatformPage()),
          ),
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
