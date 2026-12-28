import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:servicesetu/core/routing/app_router.dart';

import 'app_test.dart' show mount;

void main() {
  testWidgets(
    '10-cycle navigation across all owner routes runs cleanly without errors',
    (tester) async {
      final container = await mount(tester, const Size(1440, 900));
      final router = container.read(routerProvider);
      const cycle = [
        '/bookings',
        '/customers',
        '/team',
        '/services',
        '/reports',
        '/settings',
        '/overview',
      ];
      for (var round = 0; round < 10; round++) {
        for (final path in cycle) {
          router.go(path);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: 'round $round: $path');
        }
      }
      await tester.pumpWidget(const SizedBox());
    },
  );
}
