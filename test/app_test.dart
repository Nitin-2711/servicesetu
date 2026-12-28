import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servicesetu/app/servicesetu_app.dart';
import 'package:servicesetu/core/routing/app_router.dart';
import 'package:servicesetu/core/routing/destinations.dart';
import 'package:servicesetu/features/settings/preferences.dart';
import 'package:servicesetu/shared/data/demo_store.dart';
import 'package:servicesetu/shared/domain/models.dart';

Future<ProviderContainer> mount(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  final fonts = FontLoader('Inter')
    ..addFont(rootBundle.load('assets/fonts/inter.ttf'));
  await fonts.load();
  final hindi = FontLoader('NotoSansDevanagari')
    ..addFont(rootBundle.load('assets/fonts/notosansdevanagari.ttf'));
  await hindi.load();
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [preferencesProvider.overrideWithValue(prefs)],
  );
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const ServiceSetuApp(),
    ),
  );
  await tester.pumpAndSettle();
  addTearDown(() {
    container.dispose();
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  return container;
}

void main() {
  for (final size in const [
    Size(360, 800),
    Size(390, 844),
    Size(768, 1024),
    Size(1024, 900),
    Size(1440, 1000),
  ]) {
    testWidgets(
      'all role routes fit ${size.width.toInt()}px with no layout exceptions',
      (tester) async {
        final container = await mount(tester, size);
        expect(tester.takeException(), isNull);
        for (final role in DemoRole.values) {
          container.read(demoProvider.notifier).switchRole(role);
          for (final destination in destinations(role)) {
            container.read(routerProvider).go(destination.path);
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: '${role.name}: ${destination.path} at $size',
            );
          }
        }
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
  testWidgets(
    'dark Hindi shell and mobile form with keyboard have no overflow',
    (tester) async {
      final container = await mount(tester, const Size(390, 844));
      await container.read(darkModeProvider.notifier).set(true);
      await container.read(languageProvider.notifier).set('hi');
      await tester.pumpAndSettle();
      expect(find.text('अवलोकन'), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.tap(find.widgetWithText(FilledButton, 'नई बुकिंग'));
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      tester.view.resetViewInsets();
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('customer cannot deep link into owner routes', (tester) async {
    final container = await mount(tester, const Size(390, 844));
    container.read(demoProvider.notifier).switchRole(DemoRole.customer);
    container.read(routerProvider).go('/reports');
    await tester.pumpAndSettle();
    expect(
      container.read(routerProvider).routeInformationProvider.value.uri.path,
      '/my-bookings',
    );
    expect(find.text('My bookings'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
    'booking form creates shared record and validates conflicting slot',
    (tester) async {
      final container = await mount(tester, const Size(1440, 1000));
      final before = container.read(demoProvider).tenantJobs.length;
      await tester.tap(find.widgetWithText(FilledButton, 'New booking'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm booking'));
      await tester.pumpAndSettle();
      expect(container.read(demoProvider).tenantJobs.length, before + 1);
      await tester.tap(find.widgetWithText(FilledButton, 'New booking'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm booking'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('overlaps an existing booking'),
        findsOneWidget,
      );
      expect(container.read(demoProvider).tenantJobs.length, before + 1);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'theme defaults light and manual preference survives provider recreation',
    (tester) async {
      final container = await mount(tester, const Size(390, 844));
      expect(container.read(darkModeProvider), false);
      await container.read(darkModeProvider.notifier).set(true);
      final prefs = container.read(preferencesProvider);
      final restored = ProviderContainer(
        overrides: [preferencesProvider.overrideWithValue(prefs)],
      );
      expect(restored.read(darkModeProvider), true);
      restored.dispose();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
