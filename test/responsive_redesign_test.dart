import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:servicesetu/core/routing/app_router.dart';
import 'package:servicesetu/features/settings/preferences.dart';
import 'package:servicesetu/shared/data/demo_store.dart';
import 'package:servicesetu/shared/domain/models.dart';

import 'app_test.dart' show mount;

void main() {
  const widths = <double>[320, 360, 390, 430, 600, 768, 1024, 1280, 1440, 1920];

  for (final width in widths) {
    testWidgets(
      'owner dashboard and reports fit ${width.toInt()}px (light & dark)',
      (tester) async {
        final container = await mount(tester, Size(width, 900));
        for (final dark in [false, true]) {
          await container.read(darkModeProvider.notifier).set(dark);
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'overview at ${width.toInt()}px dark=$dark',
          );
          container.read(routerProvider).go('/reports');
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'reports at ${width.toInt()}px dark=$dark',
          );
          container.read(routerProvider).go('/overview');
          await tester.pumpAndSettle();
        }
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets('320px super admin platform view fits cleanly', (tester) async {
    final container = await mount(tester, const Size(320, 800));
    container.read(demoProvider.notifier).switchRole(DemoRole.admin);
    container.read(routerProvider).go('/platform');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
