import 'package:flutter/material.dart';

enum DemoRole {
  owner('Owner', Icons.space_dashboard_outlined),
  technician('Technician', Icons.handyman_outlined),
  customer('Customer', Icons.person_outline),
  admin('Platform admin', Icons.admin_panel_settings_outlined);

  const DemoRole(this.label, this.icon);
  final String label;
  final IconData icon;
}

enum JobStatus {
  requested('Requested'),
  confirmed('Confirmed'),
  assigned('Assigned'),
  accepted('Accepted'),
  inspecting('Inspecting'),
  quoted('Awaiting approval'),
  approved('Approved'),
  inProgress('In progress'),
  completed('Completed'),
  paid('Paid'),
  cancelled('Cancelled');

  const JobStatus(this.label);
  final String label;
  bool get terminal => this == paid || this == cancelled;
}

class JobFlow {
  static const transitions = <JobStatus, Set<JobStatus>>{
    JobStatus.requested: {JobStatus.confirmed, JobStatus.cancelled},
    JobStatus.confirmed: {JobStatus.assigned, JobStatus.cancelled},
    JobStatus.assigned: {
      JobStatus.accepted,
      JobStatus.confirmed,
      JobStatus.cancelled,
    },
    JobStatus.accepted: {JobStatus.inspecting, JobStatus.cancelled},
    JobStatus.inspecting: {JobStatus.quoted, JobStatus.cancelled},
    JobStatus.quoted: {
      JobStatus.approved,
      JobStatus.inspecting,
      JobStatus.cancelled,
    },
    JobStatus.approved: {JobStatus.inProgress, JobStatus.cancelled},
    JobStatus.inProgress: {JobStatus.completed},
    JobStatus.completed: {JobStatus.paid},
  };
  static bool canMove(JobStatus from, JobStatus to) =>
      transitions[from]?.contains(to) ?? false;
  static bool roleCanMove(DemoRole role, JobStatus from, JobStatus to) {
    if (!canMove(from, to)) return false;
    if (to == JobStatus.cancelled) {
      return role == DemoRole.owner ||
          (role == DemoRole.customer && from == JobStatus.requested);
    }
    if (from == JobStatus.quoted) return role == DemoRole.customer;
    if (to == JobStatus.confirmed && from == JobStatus.requested ||
        to == JobStatus.assigned) {
      return role == DemoRole.owner;
    }
    if (from == JobStatus.completed) {
      return role == DemoRole.owner || role == DemoRole.technician;
    }
    return role == DemoRole.technician;
  }
}

enum SubscriptionPlan {
  starter('Starter', 49900, 3),
  growth('Growth', 99900, 10),
  pro('Pro', 199900, 50);

  const SubscriptionPlan(this.label, this.monthlyPricePaise, this.maxTechs);
  final String label;
  final int monthlyPricePaise, maxTechs;
}

enum FeatureFlag {
  inventory('Inventory'),
  expenses('Expenses'),
  amc('AMC contracts'),
  exports('Report export');

  const FeatureFlag(this.label);
  final String label;
}

class Business {
  const Business({
    required this.id,
    required this.name,
    required this.slug,
    required this.kind,
    required this.address,
    required this.phone,
    this.color = const Color(0xff047857),
    this.active = true,
    this.plan = SubscriptionPlan.growth,
    this.enabledFlags = const {
      FeatureFlag.inventory,
      FeatureFlag.expenses,
      FeatureFlag.amc,
      FeatureFlag.exports,
    },
  });
  final String id, name, slug, kind, address, phone;
  final Color color;
  final bool active;
  final SubscriptionPlan plan;
  final Set<FeatureFlag> enabledFlags;
  bool hasFeature(FeatureFlag flag) => enabledFlags.contains(flag);
  Business copyWith({
    String? name,
    String? phone,
    String? address,
    Color? color,
    bool? active,
    SubscriptionPlan? plan,
    Set<FeatureFlag>? enabledFlags,
  }) => Business(
    id: id,
    name: name ?? this.name,
    slug: slug,
    kind: kind,
    address: address ?? this.address,
    phone: phone ?? this.phone,
    color: color ?? this.color,
    active: active ?? this.active,
    plan: plan ?? this.plan,
    enabledFlags: enabledFlags ?? this.enabledFlags,
  );
}

class Customer {
  const Customer(this.id, this.businessId, this.name, this.phone, this.area);
  final String id, businessId, name, phone, area;
  Customer copyWith({String? name, String? phone, String? area}) => Customer(
    id,
    businessId,
    name ?? this.name,
    phone ?? this.phone,
    area ?? this.area,
  );
}

class Service {
  const Service(
    this.id,
    this.businessId,
    this.name,
    this.description,
    this.price,
    this.minutes, {
    this.active = true,
  });
  final String id, businessId, name, description;
  final int price, minutes;
  final bool active;
  Service copyWith({
    String? name,
    String? description,
    int? price,
    int? minutes,
    bool? active,
  }) => Service(
    id,
    businessId,
    name ?? this.name,
    description ?? this.description,
    price ?? this.price,
    minutes ?? this.minutes,
    active: active ?? this.active,
  );
}

class Technician {
  const Technician(
    this.id,
    this.businessId,
    this.name,
    this.specialty, {
    this.active = true,
  });
  final String id, businessId, name, specialty;
  final bool active;
  Technician copyWith({String? name, String? specialty, bool? active}) =>
      Technician(
        id,
        businessId,
        name ?? this.name,
        specialty ?? this.specialty,
        active: active ?? this.active,
      );
}

class JobEvent {
  const JobEvent(this.at, this.message);
  final DateTime at;
  final String message;
}

class JobAttachment {
  const JobAttachment({
    required this.id,
    required this.label,
    required this.kind,
    required this.addedBy,
    required this.addedAt,
  });
  final String id, label, kind, addedBy;
  final DateTime addedAt;
}

class PaymentEntry {
  const PaymentEntry({
    required this.id,
    required this.businessId,
    required this.jobId,
    required this.amountPaise,
    required this.method,
    required this.recordedAt,
  });
  final String id, businessId, jobId, method;
  final int amountPaise;
  final DateTime recordedAt;
}

class InventoryItem {
  const InventoryItem({
    required this.id,
    required this.businessId,
    required this.name,
    required this.sku,
    required this.quantity,
    required this.minQuantity,
    required this.unitPricePaise,
  });
  final String id, businessId, name, sku;
  final int quantity, minQuantity, unitPricePaise;
  bool get isLow => quantity <= minQuantity;
  InventoryItem copyWith({
    String? name,
    int? quantity,
    int? minQuantity,
    int? unitPricePaise,
  }) => InventoryItem(
    id: id,
    businessId: businessId,
    name: name ?? this.name,
    sku: sku,
    quantity: quantity ?? this.quantity,
    minQuantity: minQuantity ?? this.minQuantity,
    unitPricePaise: unitPricePaise ?? this.unitPricePaise,
  );
}

class Expense {
  const Expense({
    required this.id,
    required this.businessId,
    required this.title,
    required this.category,
    required this.amountPaise,
    required this.recordedAt,
  });
  final String id, businessId, title, category;
  final int amountPaise;
  final DateTime recordedAt;
}

class AmcContract {
  const AmcContract({
    required this.id,
    required this.businessId,
    required this.customerId,
    required this.serviceId,
    required this.annualPricePaise,
    required this.nextDueAt,
    this.active = true,
  });
  final String id, businessId, customerId, serviceId;
  final int annualPricePaise;
  final DateTime nextDueAt;
  final bool active;
  AmcContract copyWith({DateTime? nextDueAt, bool? active}) => AmcContract(
    id: id,
    businessId: businessId,
    customerId: customerId,
    serviceId: serviceId,
    annualPricePaise: annualPricePaise,
    nextDueAt: nextDueAt ?? this.nextDueAt,
    active: active ?? this.active,
  );
}

class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.at,
    required this.actor,
    required this.businessId,
    required this.message,
  });
  final String id, actor, businessId, message;
  final DateTime at;
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.businessId,
    required this.title,
    required this.body,
    required this.at,
    this.read = false,
  });
  final String id, businessId, title, body;
  final DateTime at;
  final bool read;
  AppNotification copyWith({bool? read}) => AppNotification(
    id: id,
    businessId: businessId,
    title: title,
    body: body,
    at: at,
    read: read ?? this.read,
  );
}

class Job {
  const Job({
    required this.id,
    required this.businessId,
    required this.customerId,
    required this.serviceId,
    required this.scheduledAt,
    required this.amount,
    this.collected = 0,
    this.status = JobStatus.requested,
    this.technicianId,
    this.invoiceNumber,
    this.paidAt,
    this.quoteNote,
    this.attachments = const [],
    this.events = const [],
  });
  final String id, businessId, customerId, serviceId;
  final String? technicianId, invoiceNumber, quoteNote;
  final DateTime scheduledAt;
  final DateTime? paidAt;
  final int amount, collected;
  final JobStatus status;
  final List<JobAttachment> attachments;
  final List<JobEvent> events;
  Job copyWith({
    DateTime? scheduledAt,
    int? amount,
    int? collected,
    JobStatus? status,
    String? technicianId,
    bool clearTechnician = false,
    String? invoiceNumber,
    DateTime? paidAt,
    String? quoteNote,
    List<JobAttachment>? attachments,
    List<JobEvent>? events,
  }) => Job(
    id: id,
    businessId: businessId,
    customerId: customerId,
    serviceId: serviceId,
    scheduledAt: scheduledAt ?? this.scheduledAt,
    amount: amount ?? this.amount,
    collected: collected ?? this.collected,
    status: status ?? this.status,
    technicianId: clearTechnician ? null : technicianId ?? this.technicianId,
    invoiceNumber: invoiceNumber ?? this.invoiceNumber,
    paidAt: paidAt ?? this.paidAt,
    quoteNote: quoteNote ?? this.quoteNote,
    attachments: attachments ?? this.attachments,
    events: events ?? this.events,
  );
}
