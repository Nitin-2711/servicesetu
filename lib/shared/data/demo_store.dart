import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models.dart';
import 'demo_seed.dart';

class DemoState {
  DemoState({
    this.role = DemoRole.owner,
    this.businessId = 'ro',
    this.selectedCustomer,
    this.selectedTechnician,
    List<Business>? businesses,
    List<Customer>? customers,
    List<Service>? services,
    List<Technician>? technicians,
    List<Job>? jobs,
    List<InventoryItem>? inventory,
    List<Expense>? expenses,
    List<AmcContract>? amcContracts,
    List<PaymentEntry>? payments,
    List<AuditEntry>? auditLog,
    List<AppNotification>? notifications,
  }) : businesses = List.unmodifiable(businesses ?? DemoSeed.businesses),
       customers = List.unmodifiable(customers ?? DemoSeed.customers),
       services = List.unmodifiable(services ?? DemoSeed.services),
       technicians = List.unmodifiable(technicians ?? DemoSeed.technicians),
       jobs = List.unmodifiable(jobs ?? DemoSeed.jobs(DateTime.now())),
       inventory = List.unmodifiable(inventory ?? DemoSeed.inventory),
       expenses = List.unmodifiable(
         expenses ?? DemoSeed.expenses(DateTime.now()),
       ),
       amcContracts = List.unmodifiable(
         amcContracts ?? DemoSeed.amcContracts(DateTime.now()),
       ),
       payments = List.unmodifiable(payments ?? const []),
       auditLog = List.unmodifiable(auditLog ?? const []),
       notifications = List.unmodifiable(notifications ?? const []);
  final String? selectedCustomer, selectedTechnician;
  final DemoRole role;
  final String businessId;
  final List<Business> businesses;
  final List<Customer> customers;
  final List<Service> services;
  final List<Technician> technicians;
  final List<Job> jobs;
  final List<InventoryItem> inventory;
  final List<Expense> expenses;
  final List<AmcContract> amcContracts;
  final List<PaymentEntry> payments;
  final List<AuditEntry> auditLog;
  final List<AppNotification> notifications;
  Business get business => businesses.firstWhere((b) => b.id == businessId);
  List<InventoryItem> get tenantInventory =>
      inventory.where((i) => i.businessId == businessId).toList();
  List<Expense> get tenantExpenses =>
      expenses.where((e) => e.businessId == businessId).toList();
  List<AmcContract> get tenantAmc =>
      amcContracts.where((a) => a.businessId == businessId).toList();
  List<PaymentEntry> get tenantPayments =>
      payments.where((p) => p.businessId == businessId).toList();
  List<AppNotification> get tenantNotifications =>
      notifications.where((n) => n.businessId == businessId).toList();
  int get unreadNotificationsCount =>
      tenantNotifications.where((n) => !n.read).length;
  List<Customer> get tenantCustomers =>
      customers.where((c) => c.businessId == businessId).toList();
  List<Service> get tenantServices =>
      services.where((s) => s.businessId == businessId).toList();
  List<Service> get activeTenantServices =>
      tenantServices.where((s) => s.active).toList();
  List<Technician> get tenantTechnicians =>
      technicians.where((t) => t.businessId == businessId).toList();
  List<Technician> get activeTenantTechnicians =>
      tenantTechnicians.where((t) => t.active).toList();
  String get customerIdentity => selectedCustomer ?? tenantCustomers.first.id;
  String get technicianIdentity =>
      selectedTechnician ?? tenantTechnicians.first.id;
  List<Job> get tenantJobs =>
      jobs.where((j) => j.businessId == businessId).toList();
  List<Job> get visibleJobs => tenantJobs
      .where(
        (j) => role == DemoRole.customer
            ? j.customerId == customerIdentity
            : role == DemoRole.technician
            ? j.technicianId == technicianIdentity
            : true,
      )
      .toList();
  Customer customer(String id) => tenantCustomers.firstWhere((c) => c.id == id);
  Service service(String id) => tenantServices.firstWhere((s) => s.id == id);
  String technicianName(String? id) => id == null
      ? 'Unassigned'
      : tenantTechnicians.firstWhere((t) => t.id == id).name;
  DemoState copyWith({
    DemoRole? role,
    String? businessId,
    String? selectedCustomer,
    String? selectedTechnician,
    List<Business>? businesses,
    List<Customer>? customers,
    List<Service>? services,
    List<Technician>? technicians,
    List<Job>? jobs,
    List<InventoryItem>? inventory,
    List<Expense>? expenses,
    List<AmcContract>? amcContracts,
    List<PaymentEntry>? payments,
    List<AuditEntry>? auditLog,
    List<AppNotification>? notifications,
  }) => DemoState(
    selectedCustomer: businessId != null
        ? null
        : selectedCustomer ?? this.selectedCustomer,
    selectedTechnician: businessId != null
        ? null
        : selectedTechnician ?? this.selectedTechnician,
    role: role ?? this.role,
    businessId: businessId ?? this.businessId,
    businesses: businesses ?? this.businesses,
    customers: customers ?? this.customers,
    services: services ?? this.services,
    technicians: technicians ?? this.technicians,
    jobs: jobs ?? this.jobs,
    inventory: inventory ?? this.inventory,
    expenses: expenses ?? this.expenses,
    amcContracts: amcContracts ?? this.amcContracts,
    payments: payments ?? this.payments,
    auditLog: auditLog ?? this.auditLog,
    notifications: notifications ?? this.notifications,
  );
}

final demoProvider = NotifierProvider<DemoStore, DemoState>(DemoStore.new);

class DemoStore extends Notifier<DemoState> {
  int _sequence = 2000;
  final Set<String> _requests = {};
  @override
  DemoState build() => DemoState();
  void switchRole(DemoRole role) => state = state.copyWith(role: role);
  void switchBusiness(String id) {
    if (!state.businesses.any((b) => b.id == id)) {
      throw StateError('Business not found.');
    }
    state = state.copyWith(businessId: id);
  }

  void switchIdentity(String id) {
    if (state.role == DemoRole.customer &&
        state.tenantCustomers.any((c) => c.id == id)) {
      state = state.copyWith(selectedCustomer: id);
    }
    if (state.role == DemoRole.technician &&
        state.tenantTechnicians.any((t) => t.id == id)) {
      state = state.copyWith(selectedTechnician: id);
    }
  }

  void _owner() {
    if (state.role != DemoRole.owner) {
      throw StateError('Only the business owner can make this change.');
    }
    _active();
  }

  void _active() {
    if (!state.business.active) {
      throw StateError(
        'This demo business is suspended. Reactivate it in the platform view.',
      );
    }
  }

  Job _job(String id) => state.visibleJobs.firstWhere(
    (j) => j.id == id,
    orElse: () => throw StateError(
      'This job is not available to the current role or business.',
    ),
  );
  void _replace(Job job) => state = state.copyWith(
    jobs: state.jobs.map((j) => j.id == job.id ? job : j).toList(),
  );
  List<JobEvent> _event(Job job, String message) => [
    ...job.events,
    JobEvent(DateTime.now(), message),
  ];
  bool _overlaps(Job j, DateTime at, Service service) =>
      at.isBefore(
        j.scheduledAt.add(
          Duration(minutes: state.service(j.serviceId).minutes),
        ),
      ) &&
      j.scheduledAt.isBefore(at.add(Duration(minutes: service.minutes)));
  void _slot(
    DateTime at,
    Service service,
    String customerId, {
    String? technicianId,
    String? excluding,
  }) {
    if (at.isBefore(DateTime.now())) {
      throw StateError('Choose a future appointment.');
    }
    final end = at.add(Duration(minutes: service.minutes));
    if (at.hour < 9 || end.hour > 18 || (end.hour == 18 && end.minute > 0)) {
      throw StateError('Appointments must fit within 9:00 AM–6:00 PM.');
    }
    for (final job in state.tenantJobs.where(
      (j) => j.id != excluding && j.status != JobStatus.cancelled,
    )) {
      if ((job.customerId == customerId ||
              technicianId != null && job.technicianId == technicianId) &&
          _overlaps(job, at, service)) {
        throw StateError(
          'This appointment overlaps an existing booking. Choose another slot.',
        );
      }
    }
  }

  String createBooking({
    required String customerId,
    required String serviceId,
    required DateTime at,
    required String requestId,
  }) {
    _active();
    if (state.role != DemoRole.owner && state.role != DemoRole.customer) {
      throw StateError('This role cannot book services.');
    }
    if (state.role == DemoRole.customer &&
        customerId != state.customerIdentity) {
      throw StateError('Customers can only book for themselves.');
    }
    state.customer(customerId);
    final service = state.service(serviceId);
    if (!service.active) {
      throw StateError('This service is currently inactive.');
    }
    if (_requests.contains(requestId)) {
      throw StateError('This request has already been submitted.');
    }
    _slot(at, service, customerId);
    final id = '${state.businessId.toUpperCase()}-${++_sequence}';
    final job = Job(
      id: id,
      businessId: state.businessId,
      customerId: customerId,
      serviceId: serviceId,
      scheduledAt: at,
      amount: service.price,
      events: [JobEvent(DateTime.now(), 'Booking requested')],
    );
    _requests.add(requestId);
    state = state.copyWith(jobs: [...state.jobs, job]);
    return id;
  }

  void transition(
    String id,
    JobStatus next, {
    String? technicianId,
    int? quote,
    String? quoteNote,
  }) {
    _active();
    final job = _job(id);
    if (!JobFlow.roleCanMove(state.role, job.status, next)) {
      throw StateError('This transition is not allowed for your role.');
    }
    if (next == JobStatus.assigned) {
      final tech = state.tenantTechnicians.where((t) => t.id == technicianId);
      if (tech.isEmpty || !tech.first.active) {
        throw StateError('Select an active technician from this business.');
      }
      if (!isTechnicianAvailableForJob(id, technicianId!)) {
        throw StateError(
          'This technician already has a job in that time slot.',
        );
      }
    }
    if (next == JobStatus.quoted && (quote == null || quote <= 0)) {
      throw StateError('Enter a positive quotation amount.');
    }
    if (next == JobStatus.paid) {
      throw StateError('Record the payment using the payment form.');
    }
    final invoice = next == JobStatus.completed
        ? '${state.businessId.toUpperCase()}-INV-${(state.tenantJobs.where((j) => j.invoiceNumber != null).length + 1).toString().padLeft(4, '0')}'
        : null;
    _replace(
      job.copyWith(
        status: next,
        technicianId: technicianId,
        clearTechnician: next == JobStatus.confirmed,
        amount: quote,
        quoteNote: quoteNote,
        invoiceNumber: invoice,
        events: _event(
          job,
          next == JobStatus.confirmed && job.status == JobStatus.assigned
              ? 'Assignment declined · returned to owner'
              : next == JobStatus.inspecting && job.status == JobStatus.quoted
              ? 'Quotation rejected · inspection reopened'
              : next.label,
        ),
      ),
    );
    _notify(
      job.businessId,
      '${job.id} · ${next.label}',
      quoteNote != null && next == JobStatus.quoted
          ? 'Quotation sent: ₹${((quote ?? job.amount) / 100).toStringAsFixed(2)} — $quoteNote'
          : 'Status updated to ${next.label}.',
    );
  }

  void addJobAttachment(String id, String label, {String kind = 'note'}) {
    _active();
    final job = _job(id);
    if (label.trim().isEmpty) {
      throw StateError('Enter a note or attachment description.');
    }
    if (state.role != DemoRole.owner && state.role != DemoRole.technician) {
      throw StateError('Only owners or assigned technicians can attach notes.');
    }
    final attachment = JobAttachment(
      id: 'att-${++_sequence}',
      label: label.trim(),
      kind: kind,
      addedBy: state.role.label,
      addedAt: DateTime.now(),
    );
    _replace(
      job.copyWith(
        attachments: [...job.attachments, attachment],
        events: _event(job, 'Attachment added ($kind): ${label.trim()}'),
      ),
    );
  }

  void recordPayment(
    String id,
    int amount,
    String requestId, {
    String method = 'cash',
  }) {
    _active();
    final job = _job(id);
    if (!JobFlow.roleCanMove(state.role, job.status, JobStatus.paid)) {
      throw StateError('Complete the service before collecting payment.');
    }
    if (_requests.contains(requestId)) {
      throw StateError('This payment has already been recorded.');
    }
    if (amount <= 0 || amount > job.amount - job.collected) {
      throw StateError('Enter an amount up to the outstanding balance.');
    }
    final total = job.collected + amount;
    final now = DateTime.now();
    final entry = PaymentEntry(
      id: 'pay-${++_sequence}',
      businessId: state.businessId,
      jobId: job.id,
      amountPaise: amount,
      method: method,
      recordedAt: now,
    );
    _requests.add(requestId);
    state = state.copyWith(
      payments: [...state.payments, entry],
      jobs: state.jobs
          .map(
            (j) => j.id == job.id
                ? job.copyWith(
                    collected: total,
                    status: total == job.amount
                        ? JobStatus.paid
                        : JobStatus.completed,
                    paidAt: now,
                    events: _event(
                      job,
                      'Demo payment recorded ($method): ₹${(amount / 100).toStringAsFixed(2)}',
                    ),
                  )
                : j,
          )
          .toList(),
    );
    _notify(
      job.businessId,
      'Payment recorded · ${job.id}',
      '₹${(amount / 100).toStringAsFixed(2)} via $method',
    );
  }

  void addInventoryItem(
    String name,
    String sku,
    int quantity,
    int minQuantity,
    int unitPricePaise,
  ) {
    _owner();
    if (name.trim().isEmpty ||
        sku.trim().isEmpty ||
        quantity < 0 ||
        minQuantity < 0 ||
        unitPricePaise <= 0) {
      throw StateError('Enter valid part name, SKU, stock and unit price.');
    }
    if (state.tenantInventory.any(
      (i) => i.sku.toLowerCase() == sku.trim().toLowerCase(),
    )) {
      throw StateError('An inventory item with this SKU already exists.');
    }
    state = state.copyWith(
      inventory: [
        ...state.inventory,
        InventoryItem(
          id: 'inv-${++_sequence}',
          businessId: state.businessId,
          name: name.trim(),
          sku: sku.trim().toUpperCase(),
          quantity: quantity,
          minQuantity: minQuantity,
          unitPricePaise: unitPricePaise,
        ),
      ],
    );
  }

  void adjustInventoryStock(String itemId, int delta) {
    _owner();
    final matches = state.tenantInventory.where((i) => i.id == itemId);
    if (matches.isEmpty) {
      throw StateError('Inventory item not found in this business.');
    }
    final nextQty = matches.first.quantity + delta;
    if (nextQty < 0) {
      throw StateError('Stock quantity cannot go below zero.');
    }
    state = state.copyWith(
      inventory: state.inventory
          .map((i) => i.id == itemId ? i.copyWith(quantity: nextQty) : i)
          .toList(),
    );
  }

  void consumePartForJob(
    String jobId,
    String itemId,
    int quantity,
    String requestId,
  ) {
    _active();
    final job = _job(jobId);
    if (state.role != DemoRole.owner && state.role != DemoRole.technician) {
      throw StateError('Only owners or assigned technicians can log parts.');
    }
    if (_requests.contains(requestId)) {
      throw StateError('This part usage has already been recorded.');
    }
    final matches = state.tenantInventory.where((i) => i.id == itemId);
    if (matches.isEmpty) {
      throw StateError('Part not found in this business.');
    }
    final item = matches.first;
    if (quantity <= 0 || item.quantity < quantity) {
      throw StateError('Insufficient stock for ${item.name}.');
    }
    _requests.add(requestId);
    state = state.copyWith(
      inventory: state.inventory
          .map(
            (i) => i.id == itemId
                ? i.copyWith(quantity: i.quantity - quantity)
                : i,
          )
          .toList(),
      jobs: state.jobs
          .map(
            (j) => j.id == job.id
                ? job.copyWith(
                    events: _event(job, 'Part used: ${item.name} × $quantity'),
                  )
                : j,
          )
          .toList(),
    );
  }

  void addExpense(
    String title,
    String category,
    int amountPaise,
    String requestId,
  ) {
    _owner();
    if (_requests.contains(requestId)) {
      throw StateError('This expense has already been recorded.');
    }
    if (title.trim().isEmpty || category.trim().isEmpty || amountPaise <= 0) {
      throw StateError('Enter an expense title, category and positive amount.');
    }
    _requests.add(requestId);
    state = state.copyWith(
      expenses: [
        ...state.expenses,
        Expense(
          id: 'exp-${++_sequence}',
          businessId: state.businessId,
          title: title.trim(),
          category: category.trim(),
          amountPaise: amountPaise,
          recordedAt: DateTime.now(),
        ),
      ],
    );
  }

  void addAmcContract(
    String customerId,
    String serviceId,
    int annualPricePaise,
    DateTime nextDueAt,
  ) {
    _owner();
    state.customer(customerId);
    state.service(serviceId);
    if (annualPricePaise <= 0) {
      throw StateError('Enter a positive annual contract amount.');
    }
    state = state.copyWith(
      amcContracts: [
        ...state.amcContracts,
        AmcContract(
          id: 'amc-${++_sequence}',
          businessId: state.businessId,
          customerId: customerId,
          serviceId: serviceId,
          annualPricePaise: annualPricePaise,
          nextDueAt: nextDueAt,
        ),
      ],
    );
  }

  void renewAmcContract(String id) {
    _owner();
    final matches = state.tenantAmc.where((a) => a.id == id);
    if (matches.isEmpty) {
      throw StateError('AMC contract not found in this business.');
    }
    final contract = matches.first;
    state = state.copyWith(
      amcContracts: state.amcContracts
          .map(
            (a) => a.id == id
                ? a.copyWith(
                    active: true,
                    nextDueAt: DateTime(
                      contract.nextDueAt.year + 1,
                      contract.nextDueAt.month,
                      contract.nextDueAt.day,
                    ),
                  )
                : a,
          )
          .toList(),
    );
  }

  void toggleAmcContract(String id) {
    _owner();
    if (!state.tenantAmc.any((a) => a.id == id)) {
      throw StateError('AMC contract not found in this business.');
    }
    state = state.copyWith(
      amcContracts: state.amcContracts
          .map((a) => a.id == id ? a.copyWith(active: !a.active) : a)
          .toList(),
    );
  }

  void _audit(String businessId, String message) {
    state = state.copyWith(
      auditLog: [
        AuditEntry(
          id: 'aud-${++_sequence}',
          at: DateTime.now(),
          actor: state.role.label,
          businessId: businessId,
          message: message,
        ),
        ...state.auditLog,
      ],
    );
  }

  void _notify(String businessId, String title, String body) {
    state = state.copyWith(
      notifications: [
        AppNotification(
          id: 'ntf-${++_sequence}',
          businessId: businessId,
          title: title,
          body: body,
          at: DateTime.now(),
        ),
        ...state.notifications,
      ],
    );
  }

  void markAllNotificationsRead() {
    state = state.copyWith(
      notifications: state.notifications
          .map(
            (n) =>
                n.businessId == state.businessId ? n.copyWith(read: true) : n,
          )
          .toList(),
    );
  }

  void setBusinessPlan(String id, SubscriptionPlan plan) {
    if (state.role != DemoRole.admin) {
      throw StateError('Platform administrator access is required.');
    }
    if (!state.businesses.any((b) => b.id == id)) {
      throw StateError('Business not found.');
    }
    state = state.copyWith(
      businesses: state.businesses
          .map((b) => b.id == id ? b.copyWith(plan: plan) : b)
          .toList(),
    );
    _audit(id, 'Subscription plan changed to ${plan.label}');
    _notify(id, 'Plan updated', 'Workspace plan is now ${plan.label}.');
  }

  void toggleFeatureFlag(String id, FeatureFlag flag) {
    if (state.role != DemoRole.admin) {
      throw StateError('Platform administrator access is required.');
    }
    final matches = state.businesses.where((b) => b.id == id);
    if (matches.isEmpty) {
      throw StateError('Business not found.');
    }
    final current = matches.first.enabledFlags;
    final next = Set<FeatureFlag>.from(current);
    final enabled = !next.contains(flag);
    if (enabled) {
      next.add(flag);
    } else {
      next.remove(flag);
    }
    state = state.copyWith(
      businesses: state.businesses
          .map((b) => b.id == id ? b.copyWith(enabledFlags: next) : b)
          .toList(),
    );
    _audit(id, '${flag.label} ${enabled ? 'enabled' : 'disabled'}');
  }

  void reschedule(String id, DateTime at) {
    _owner();
    final job = _job(id);
    if (job.status != JobStatus.requested &&
        job.status != JobStatus.confirmed) {
      throw StateError('Only unassigned bookings can be rescheduled.');
    }
    _slot(at, state.service(job.serviceId), job.customerId, excluding: id);
    _replace(
      job.copyWith(
        scheduledAt: at,
        events: _event(job, 'Appointment rescheduled'),
      ),
    );
  }

  bool isTechnicianAvailableForJob(String jobId, String technicianId) {
    final matches = state.tenantJobs.where((j) => j.id == jobId);
    if (matches.isEmpty) return false;
    final job = matches.first;
    final tech = state.tenantTechnicians.where((t) => t.id == technicianId);
    if (tech.isEmpty || !tech.first.active) return false;
    final service = state.service(job.serviceId);
    for (final other in state.tenantJobs.where(
      (j) =>
          j.id != jobId &&
          j.technicianId == technicianId &&
          !j.status.terminal &&
          j.status != JobStatus.completed,
    )) {
      if (_overlaps(other, job.scheduledAt, service)) {
        return false;
      }
    }
    return true;
  }

  void updateCustomer(String id, String name, String phone, String area) {
    _owner();
    if (!state.tenantCustomers.any((c) => c.id == id)) {
      throw StateError('Customer not found in this business.');
    }
    if (name.trim().isEmpty ||
        area.trim().isEmpty ||
        !RegExp(r'^[6-9]\d{9}$').hasMatch(phone)) {
      throw StateError(
        'Enter a name, area and valid 10-digit Indian mobile number.',
      );
    }
    if (state.tenantCustomers.any((c) => c.id != id && c.phone == phone)) {
      throw StateError('A customer with this number already exists.');
    }
    state = state.copyWith(
      customers: state.customers
          .map(
            (c) => c.id == id
                ? c.copyWith(name: name.trim(), phone: phone, area: area.trim())
                : c,
          )
          .toList(),
    );
  }

  void updateService(
    String id,
    String name,
    String description,
    int price,
    int minutes,
  ) {
    _owner();
    if (!state.tenantServices.any((s) => s.id == id)) {
      throw StateError('Service not found in this business.');
    }
    if (name.trim().isEmpty ||
        description.trim().isEmpty ||
        price <= 0 ||
        minutes < 15 ||
        minutes > 480) {
      throw StateError(
        'Enter service details, a positive price and duration of 15–480 minutes.',
      );
    }
    state = state.copyWith(
      services: state.services
          .map(
            (s) => s.id == id
                ? s.copyWith(
                    name: name.trim(),
                    description: description.trim(),
                    price: price,
                    minutes: minutes,
                  )
                : s,
          )
          .toList(),
    );
  }

  void toggleServiceActive(String id) {
    _owner();
    if (!state.tenantServices.any((s) => s.id == id)) {
      throw StateError('Service not found in this business.');
    }
    state = state.copyWith(
      services: state.services
          .map((s) => s.id == id ? s.copyWith(active: !s.active) : s)
          .toList(),
    );
  }

  void updateTechnician(String id, String name, String specialty) {
    _owner();
    if (!state.tenantTechnicians.any((t) => t.id == id)) {
      throw StateError('Technician not found in this business.');
    }
    if (name.trim().isEmpty || specialty.trim().isEmpty) {
      throw StateError('Enter a name and specialty.');
    }
    state = state.copyWith(
      technicians: state.technicians
          .map(
            (t) => t.id == id
                ? t.copyWith(name: name.trim(), specialty: specialty.trim())
                : t,
          )
          .toList(),
    );
  }

  void toggleTechnicianActive(String id) {
    _owner();
    if (!state.tenantTechnicians.any((t) => t.id == id)) {
      throw StateError('Technician not found in this business.');
    }
    state = state.copyWith(
      technicians: state.technicians
          .map((t) => t.id == id ? t.copyWith(active: !t.active) : t)
          .toList(),
    );
  }

  void addCustomer(String name, String phone, String area) {
    _owner();
    if (name.trim().isEmpty ||
        area.trim().isEmpty ||
        !RegExp(r'^[6-9]\d{9}$').hasMatch(phone)) {
      throw StateError(
        'Enter a name, area and valid 10-digit Indian mobile number.',
      );
    }
    if (state.tenantCustomers.any((c) => c.phone == phone)) {
      throw StateError('A customer with this number already exists.');
    }
    state = state.copyWith(
      customers: [
        ...state.customers,
        Customer(
          'c${++_sequence}',
          state.businessId,
          name.trim(),
          phone,
          area.trim(),
        ),
      ],
    );
  }

  void addService(String name, String description, int price, int minutes) {
    _owner();
    if (name.trim().isEmpty ||
        description.trim().isEmpty ||
        price <= 0 ||
        minutes < 15 ||
        minutes > 480) {
      throw StateError(
        'Enter service details, a positive price and duration of 15–480 minutes.',
      );
    }
    state = state.copyWith(
      services: [
        ...state.services,
        Service(
          's${++_sequence}',
          state.businessId,
          name.trim(),
          description.trim(),
          price,
          minutes,
        ),
      ],
    );
  }

  void addTechnician(String name, String specialty) {
    _owner();
    if (name.trim().isEmpty || specialty.trim().isEmpty) {
      throw StateError('Enter a name and specialty.');
    }
    state = state.copyWith(
      technicians: [
        ...state.technicians,
        Technician(
          't${++_sequence}',
          state.businessId,
          name.trim(),
          specialty.trim(),
        ),
      ],
    );
  }

  void updateBusiness(Business business) {
    _owner();
    if (business.id != state.businessId ||
        business.name.trim().isEmpty ||
        business.address.trim().isEmpty ||
        !RegExp(r'^[6-9]\d{9}$').hasMatch(business.phone)) {
      throw StateError(
        'Enter a business name, address and valid Indian mobile number.',
      );
    }
    state = state.copyWith(
      businesses: state.businesses
          .map((b) => b.id == business.id ? business : b)
          .toList(),
    );
  }

  void toggleBusiness(String id) {
    if (state.role != DemoRole.admin) {
      throw StateError('Platform administrator access is required.');
    }
    final matches = state.businesses.where((b) => b.id == id);
    if (matches.isEmpty) throw StateError('Business not found.');
    final nextActive = !matches.first.active;
    state = state.copyWith(
      businesses: state.businesses
          .map((b) => b.id == id ? b.copyWith(active: nextActive) : b)
          .toList(),
    );
    _audit(id, nextActive ? 'Business reactivated' : 'Business suspended');
  }
}
