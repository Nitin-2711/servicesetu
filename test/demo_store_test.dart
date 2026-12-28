import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:servicesetu/shared/data/demo_store.dart';
import 'package:servicesetu/shared/domain/models.dart';
import 'package:servicesetu/core/utils/format.dart';

void main() {
  late ProviderContainer container;
  late DemoStore store;
  DemoState state() => container.read(demoProvider);
  Job job(String id) => state().jobs.firstWhere((j) => j.id == id);
  DateTime slot(int day, [int hour = 10]) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + day, hour);
  }

  String book({String customer = 'c1', int day = 2, String token = 'book'}) =>
      store.createBooking(
        customerId: customer,
        serviceId: 's1',
        at: slot(day),
        requestId: token,
      );
  setUp(() {
    container = ProviderContainer();
    store = container.read(demoProvider.notifier);
  });
  tearDown(() => container.dispose());

  test('money uses exact paise and rejects excessive precision', () {
    expect(parseMoney('499.01'), 49901);
    expect(parseMoney('1.1'), 110);
    expect(parseMoney('0.001'), isNull);
    expect(parseMoney('-1'), isNull);
    expect(parseMoney('NaN'), isNull);
  });
  test('business data and writes stay tenant scoped', () {
    final id = book();
    store.switchBusiness('ac');
    expect(state().tenantJobs.every((j) => j.businessId == 'ac'), isTrue);
    expect(() => store.transition(id, JobStatus.confirmed), throwsStateError);
    expect(
      () => store.createBooking(
        customerId: 'c1',
        serviceId: 's4',
        at: slot(3),
        requestId: 'other',
      ),
      throwsStateError,
    );
    expect(state().business.name, 'City AC Services');
    store.switchBusiness('ro');
    expect(job(id).status, JobStatus.requested);
  });
  test('full workflow, quotation rejection, partial payment and duplicate protection', () {
    final id = book();
    expect(() => store.transition(id, JobStatus.completed), throwsStateError);
    store.transition(id, JobStatus.confirmed);
    store.transition(id, JobStatus.assigned, technicianId: 't1');
    store.switchRole(DemoRole.technician);
    store.transition(id, JobStatus.accepted);
    store.transition(id, JobStatus.inspecting);
    store.transition(id, JobStatus.quoted, quote: 72550);
    expect(() => store.transition(id, JobStatus.approved), throwsStateError);
    store.switchRole(DemoRole.customer);
    store.transition(id, JobStatus.inspecting);
    store.switchRole(DemoRole.technician);
    store.transition(id, JobStatus.quoted, quote: 70000);
    store.switchRole(DemoRole.customer);
    store.transition(id, JobStatus.approved);
    store.switchRole(DemoRole.technician);
    store.transition(id, JobStatus.inProgress);
    store.transition(id, JobStatus.completed);
    final invoice = job(id).invoiceNumber;
    expect(invoice, isNotNull);
    store.recordPayment(id, 30000, 'pay1');
    expect(job(id).status, JobStatus.completed);
    expect(job(id).collected, 30000);
    expect(() => store.recordPayment(id, 30000, 'pay1'), throwsStateError);
    expect(() => store.recordPayment(id, 50000, 'pay2'), throwsStateError);
    store.recordPayment(id, 40000, 'pay2');
    expect(job(id).status, JobStatus.paid);
    expect(job(id).invoiceNumber, invoice);
    expect(() => store.recordPayment(id, 1, 'pay3'), throwsStateError);
  });
  test('booking rejects overlap, repeated requests and invalid hours', () {
    book();
    expect(() => book(token: 'duplicate'), throwsStateError);
    expect(() => book(day: 3), throwsStateError);
    expect(
      () => store.createBooking(
        customerId: 'c1',
        serviceId: 's1',
        at: slot(3, 18),
        requestId: 'late',
      ),
      throwsStateError,
    );
    expect(
      () => store.createBooking(
        customerId: 'c1',
        serviceId: 's1',
        at: slot(-2),
        requestId: 'past',
      ),
      throwsStateError,
    );
  });
  test('assignment prevents overlapping technician work and cross-tenant assignment', () {
    final first = book();
    final second = book(customer: 'c2', token: 'second');
    store.transition(first, JobStatus.confirmed);
    store.transition(second, JobStatus.confirmed);
    expect(
      () => store.transition(first, JobStatus.assigned, technicianId: 't3'),
      throwsStateError,
    );
    store.transition(first, JobStatus.assigned, technicianId: 't1');
    expect(
      () => store.transition(second, JobStatus.assigned, technicianId: 't1'),
      throwsStateError,
    );
    store.transition(second, JobStatus.assigned, technicianId: 't2');
  });
  test(
    'declining an assignment clears technician and permits reassignment',
    () {
      final id = book();
      store.transition(id, JobStatus.confirmed);
      store.transition(id, JobStatus.assigned, technicianId: 't1');
      store.switchRole(DemoRole.technician);
      store.transition(id, JobStatus.confirmed);
      expect(job(id).technicianId, isNull);
      expect(state().visibleJobs.any((j) => j.id == id), isFalse);
      store.switchRole(DemoRole.owner);
      store.transition(id, JobStatus.assigned, technicianId: 't2');
      expect(job(id).technicianId, 't2');
    },
  );
  test('customers and technicians see only their own records', () {
    store.switchRole(DemoRole.customer);
    expect(state().visibleJobs.every((j) => j.customerId == 'c1'), isTrue);
    expect(() => book(customer: 'c2'), throwsStateError);
    store.switchIdentity('c2');
    expect(state().visibleJobs.every((j) => j.customerId == 'c2'), isTrue);
    store.switchRole(DemoRole.technician);
    store.switchIdentity('t2');
    expect(state().visibleJobs.every((j) => j.technicianId == 't2'), isTrue);
    store.switchBusiness('ac');
    expect(state().technicianIdentity, 't3');
  });
  test('reschedule and cancellation preserve a history and stop future transitions', () {
    final id = book();
    store.reschedule(id, slot(4));
    expect(job(id).scheduledAt, slot(4));
    store.transition(id, JobStatus.cancelled);
    expect(job(id).events.length, 3);
    expect(() => store.transition(id, JobStatus.confirmed), throwsStateError);
  });
  test('platform suspension blocks writes and can be reversed', () {
    store.switchRole(DemoRole.admin);
    store.toggleBusiness('ro');
    store.switchRole(DemoRole.owner);
    expect(() => book(), throwsStateError);
    store.switchRole(DemoRole.admin);
    store.toggleBusiness('ro');
    store.switchRole(DemoRole.owner);
    expect(book(), isNotEmpty);
  });
  test(
    'catalogue additions are shared and customer phone numbers are unique',
    () {
      store.addCustomer('Test Person', '9876543210', 'Civil Lines');
      expect(
        () => store.addCustomer('Duplicate', '9876543210', 'Civil Lines'),
        throwsStateError,
      );
      store.addService('Inspection', 'Water inspection', 35000, 30);
      store.addTechnician('New Technician', 'Water quality');
      expect(state().tenantServices.last.name, 'Inspection');
      store.switchBusiness('ac');
      expect(
        state().tenantServices.any((s) => s.name == 'Inspection'),
        isFalse,
      );
    },
  );
}
