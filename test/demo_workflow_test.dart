import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:servicesetu/core/routing/app_router.dart';
import 'package:servicesetu/shared/data/demo_store.dart';
import 'package:servicesetu/shared/domain/models.dart';

import 'app_test.dart' show mount;

void main() {
  testWidgets(
    'UI integration: booking → confirmation → quotation → approval → payment',
    (tester) async {
      final container = await mount(tester, const Size(1440, 1000));
      Future<void> press(String label) async {
        final target = find.text(label).last;
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: label);
      }

      Future<void> role(DemoRole role) async {
        await tester.tap(find.byType(DropdownButton<DemoRole>));
        await tester.pumpAndSettle();
        await press(role.label);
      }

      await press('New booking');
      await press('Confirm booking');
      final id = container.read(demoProvider).tenantJobs.last.id;
      Future<void> openJob() async {
        container.read(routerProvider).go(switch (container
            .read(demoProvider)
            .role) {
          DemoRole.technician => '/jobs',
          DemoRole.customer => '/my-bookings',
          _ => '/bookings',
        });
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, id);
        await tester.pumpAndSettle();
        await press('Aarav Sharma');
      }

      await openJob();
      await press('Confirm booking');
      await press('Assign technician');
      await press('Ravi Kumar · RO specialist');
      await tester.tap(find.byTooltip('Close job details'));
      await tester.pumpAndSettle();
      await role(DemoRole.technician);
      await openJob();
      await press('Accept assignment');
      await press('Start inspection');
      await press('Send quotation');
      await press('Send for approval');
      await tester.tap(find.byTooltip('Close job details'));
      await tester.pumpAndSettle();
      await role(DemoRole.customer);
      await openJob();
      await press('Approve quotation');
      await tester.tap(find.byTooltip('Close job details'));
      await tester.pumpAndSettle();
      await role(DemoRole.technician);
      await openJob();
      await press('Start service');
      await press('Complete service');
      await press('Record payment');
      await tester.enterText(find.byType(TextField).last, '200');
      await press('Record payment');
      var job = container.read(demoProvider).jobs.firstWhere((j) => j.id == id);
      expect(job.collected, 20000);
      expect(job.status, JobStatus.completed);
      await press('Record payment');
      await press('Record payment');
      job = container.read(demoProvider).jobs.firstWhere((j) => j.id == id);
      expect(job.status, JobStatus.paid);
      expect(job.collected, job.amount);
      expect(job.invoiceNumber, isNotNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
