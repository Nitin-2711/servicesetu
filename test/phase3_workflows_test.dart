import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:servicesetu/core/routing/app_router.dart';
import 'package:servicesetu/shared/data/demo_store.dart';
import 'package:servicesetu/shared/domain/models.dart';

import 'app_test.dart' show mount;

void main() {
  late ProviderContainer container;
  late DemoStore store;
  DemoState state() => container.read(demoProvider);
  DateTime slot(int day, [int hour = 10]) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + day, hour);
  }

  setUp(() {
    container = ProviderContainer();
    store = container.read(demoProvider.notifier);
  });
  tearDown(() => container.dispose());

  test('customer edit validates uniqueness and tenant scope', () {
    store.updateCustomer('c1', 'Aarav S.', '9876501099', 'Model Town');
    expect(state().customer('c1').name, 'Aarav S.');
    expect(
      () => store.updateCustomer('c1', 'Aarav', '9876501002', 'Civil Lines'),
      throwsStateError,
    );
    expect(
      () => store.updateCustomer('c5', 'Cross', '9876501088', 'Civil Lines'),
      throwsStateError,
    );
  });

  test('service pause blocks new bookings while preserving history', () {
    final jobId = store.createBooking(
      customerId: 'c1',
      serviceId: 's1',
      at: slot(2),
      requestId: 'before-pause',
    );
    store.toggleServiceActive('s1');
    expect(state().service('s1').active, isFalse);
    expect(state().jobs.firstWhere((j) => j.id == jobId).serviceId, 's1');
    expect(
      () => store.createBooking(
        customerId: 'c2',
        serviceId: 's1',
        at: slot(3),
        requestId: 'during-pause',
      ),
      throwsStateError,
    );
    store.toggleServiceActive('s1');
    store.updateService('s1', 'RO Pro Service', 'Updated desc', 59900, 75);
    expect(state().service('s1').price, 59900);
    expect(state().service('s1').minutes, 75);
  });

  test('technician edit, inactive guard and availability helper', () {
    final j1 = store.createBooking(
      customerId: 'c1',
      serviceId: 's1',
      at: slot(2),
      requestId: 'j1',
    );
    final j2 = store.createBooking(
      customerId: 'c2',
      serviceId: 's1',
      at: slot(2),
      requestId: 'j2',
    );
    store.transition(j1, JobStatus.confirmed);
    store.transition(j2, JobStatus.confirmed);
    store.transition(j1, JobStatus.assigned, technicianId: 't1');

    expect(store.isTechnicianAvailableForJob(j2, 't1'), isFalse);
    expect(store.isTechnicianAvailableForJob(j2, 't2'), isTrue);

    store.updateTechnician('t2', 'Imran K.', 'Senior installer');
    expect(
      state().tenantTechnicians.firstWhere((t) => t.id == 't2').name,
      'Imran K.',
    );

    store.toggleTechnicianActive('t2');
    expect(store.isTechnicianAvailableForJob(j2, 't2'), isFalse);
    expect(
      () => store.transition(j2, JobStatus.assigned, technicianId: 't2'),
      throwsStateError,
    );
  });

  testWidgets('E2E: customer edit → prefilled booking → calendar view', (
    tester,
  ) async {
    final c = await mount(tester, const Size(1280, 900));
    c.read(routerProvider).go('/customers');
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Edit Aarav Sharma'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextField),
          )
          .first,
      'Aarav Updated',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save changes'));
    await tester.pumpAndSettle();
    expect(find.text('Aarav Updated'), findsOneWidget);

    await tester.tap(find.byTooltip('Book for Aarav Updated'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Confirm booking'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    c.read(routerProvider).go('/bookings');
    await tester.pumpAndSettle();
    await tester.tap(find.text('List view'));
    await tester.pumpAndSettle();
    expect(find.text('Calendar view'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Today'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Next week'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
