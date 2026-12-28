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

  test('Phase 4: quote notes, attachments and role guards', () {
    final id = store.createBooking(
      customerId: 'c1',
      serviceId: 's1',
      at: slot(2),
      requestId: 'p4-book',
    );
    store.transition(id, JobStatus.confirmed);
    store.transition(id, JobStatus.assigned, technicianId: 't1');
    store.switchRole(DemoRole.technician);
    store.transition(id, JobStatus.accepted);
    store.transition(id, JobStatus.inspecting);
    store.addJobAttachment(id, 'Old sediment cartridge photo', kind: 'photo');
    store.transition(
      id,
      JobStatus.quoted,
      quote: 75000,
      quoteNote: 'Includes sediment + carbon filter',
    );

    final quoted = state().jobs.firstWhere((j) => j.id == id);
    expect(quoted.quoteNote, 'Includes sediment + carbon filter');
    expect(quoted.attachments.length, 1);

    // Customer cannot add attachments directly.
    store.switchRole(DemoRole.customer);
    expect(
      () => store.addJobAttachment(id, 'Unauthorized note'),
      throwsStateError,
    );
    // Customer approves quote and sees notification generated.
    store.transition(id, JobStatus.approved);
    expect(state().unreadNotificationsCount, greaterThan(0));
  });

  test('Phase 5: inventory, atomic part use, expenses, ledger and AMC', () {
    final id = store.createBooking(
      customerId: 'c1',
      serviceId: 's1',
      at: slot(2),
      requestId: 'p5-book',
    );
    final beforeQty = state().tenantInventory
        .firstWhere((i) => i.id == 'i1')
        .quantity;
    store.consumePartForJob(id, 'i1', 1, 'part-1');
    expect(
      state().tenantInventory.firstWhere((i) => i.id == 'i1').quantity,
      beforeQty - 1,
    );
    // Duplicate part consumption rejected.
    expect(
      () => store.consumePartForJob(id, 'i1', 1, 'part-1'),
      throwsStateError,
    );
    // Insufficient stock rejected.
    expect(
      () => store.consumePartForJob(id, 'i1', 99, 'part-big'),
      throwsStateError,
    );

    // Duplicate SKU rejected.
    expect(
      () => store.addInventoryItem('Dup', 'RO-SED-01', 1, 1, 1000),
      throwsStateError,
    );

    // Expense ledger & duplicate guard.
    store.addExpense('Parking', 'Travel', 10000, 'exp-1');
    expect(
      () => store.addExpense('Parking', 'Travel', 10000, 'exp-1'),
      throwsStateError,
    );
    expect(
      state().tenantExpenses.fold(0, (s, e) => s + e.amountPaise),
      45000 + 120000 + 10000,
    );

    // Payment ledger tracks partial payments in paise.
    store.transition(id, JobStatus.confirmed);
    store.transition(id, JobStatus.assigned, technicianId: 't1');
    store.switchRole(DemoRole.technician);
    store.transition(id, JobStatus.accepted);
    store.transition(id, JobStatus.inspecting);
    store.transition(id, JobStatus.quoted, quote: 50000);
    store.switchRole(DemoRole.customer);
    store.transition(id, JobStatus.approved);
    store.switchRole(DemoRole.technician);
    store.transition(id, JobStatus.inProgress);
    store.transition(id, JobStatus.completed);
    store.recordPayment(id, 20000, 'p5-pay1', method: 'upi');
    store.recordPayment(id, 30000, 'p5-pay2', method: 'cash');
    expect(state().tenantPayments.length, 2);
    expect(state().tenantPayments.fold(0, (s, p) => s + p.amountPaise), 50000);

    // AMC renew advances due date by 1 year.
    store.switchRole(DemoRole.owner);
    final oldDue = state().tenantAmc.first.nextDueAt;
    store.renewAmcContract(state().tenantAmc.first.id);
    expect(state().tenantAmc.first.nextDueAt.year, oldDue.year + 1);
  });

  test(
    'Phase 6: super admin plans, feature flags, audit log and isolation',
    () {
      expect(
        () => store.setBusinessPlan('ro', SubscriptionPlan.pro),
        throwsStateError,
      );
      expect(
        () => store.toggleFeatureFlag('ro', FeatureFlag.inventory),
        throwsStateError,
      );

      store.switchRole(DemoRole.admin);
      store.setBusinessPlan('ro', SubscriptionPlan.pro);
      expect(state().business.plan, SubscriptionPlan.pro);

      store.toggleFeatureFlag('ro', FeatureFlag.amc);
      expect(state().business.hasFeature(FeatureFlag.amc), isFalse);
      // Other tenant unaffected.
      store.switchBusiness('ac');
      expect(state().business.hasFeature(FeatureFlag.amc), isTrue);
      expect(state().business.plan, SubscriptionPlan.growth);

      expect(state().auditLog.length, 2);
    },
  );

  testWidgets('Phase 5 & 6 UI: reports tabs and platform admin controls fit', (
    tester,
  ) async {
    final c = await mount(tester, const Size(390, 844));
    c.read(routerProvider).go('/reports');
    await tester.pumpAndSettle();
    for (final label in ['Expenses', 'Payments', 'Summary']) {
      await tester.tap(find.widgetWithText(ChoiceChip, label));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: label);
    }

    c.read(demoProvider.notifier).switchRole(DemoRole.admin);
    c.read(routerProvider).go('/platform');
    await tester.pumpAndSettle();
    expect(find.textContaining('MRR'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
