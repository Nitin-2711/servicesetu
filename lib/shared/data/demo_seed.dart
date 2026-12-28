import 'package:flutter/material.dart';

import '../domain/models.dart';

class DemoSeed {
  static const businesses = [
    Business(
      id: 'ro',
      name: 'Bareilly RO Care',
      slug: 'bareilly-ro-care',
      kind: 'RO service',
      address: 'Civil Lines, Bareilly, Uttar Pradesh',
      phone: '9876500101',
    ),
    Business(
      id: 'ac',
      name: 'City AC Services',
      slug: 'city-ac-services',
      kind: 'AC repair',
      address: 'Rajendra Nagar, Bareilly, Uttar Pradesh',
      phone: '9876500202',
      color: Color(0xff0369a1),
    ),
  ];
  static const customers = [
    Customer('c1', 'ro', 'Aarav Sharma', '9876501001', 'Civil Lines'),
    Customer('c2', 'ro', 'Priya Verma', '9876501002', 'Rajendra Nagar'),
    Customer('c3', 'ro', 'Mohit Gupta', '9876501003', 'Izzatnagar'),
    Customer('c4', 'ro', 'Neha Singh', '9876501004', 'Model Town'),
    Customer('c5', 'ac', 'Ananya Patel', '9876502001', 'Civil Lines'),
    Customer('c6', 'ac', 'Rohan Mehra', '9876502002', 'Green Park'),
  ];
  static const services = [
    Service(
      's1',
      'ro',
      'RO general service',
      'Filter cleaning, water quality check and complete inspection.',
      49900,
      60,
    ),
    Service(
      's2',
      'ro',
      'Filter replacement',
      'Fresh filters, fitting and water quality testing.',
      149900,
      90,
    ),
    Service(
      's3',
      'ro',
      'RO installation',
      'Wall mounting, plumbing connection and first-use setup.',
      79900,
      90,
    ),
    Service(
      's4',
      'ac',
      'AC deep cleaning',
      'Indoor and outdoor unit cleaning with performance check.',
      69900,
      90,
    ),
    Service(
      's5',
      'ac',
      'AC repair visit',
      'Diagnosis and repair estimate for cooling or electrical faults.',
      39900,
      60,
    ),
    Service(
      's6',
      'ac',
      'AC installation',
      'Standard installation, connections and cooling test.',
      159900,
      120,
    ),
  ];
  static const technicians = [
    Technician('t1', 'ro', 'Ravi Kumar', 'RO specialist'),
    Technician('t2', 'ro', 'Imran Khan', 'Installation specialist'),
    Technician('t3', 'ac', 'Sahil Ansari', 'AC specialist'),
    Technician('t4', 'ac', 'Deepak Yadav', 'Cooling technician'),
  ];
  static const inventory = [
    InventoryItem(
      id: 'i1',
      businessId: 'ro',
      name: 'Sediment filter',
      sku: 'RO-SED-01',
      quantity: 2,
      minQuantity: 5,
      unitPricePaise: 18000,
    ),
    InventoryItem(
      id: 'i2',
      businessId: 'ro',
      name: 'Carbon filter',
      sku: 'RO-CAR-02',
      quantity: 1,
      minQuantity: 3,
      unitPricePaise: 24000,
    ),
    InventoryItem(
      id: 'i3',
      businessId: 'ro',
      name: 'RO membrane',
      sku: 'RO-MEM-03',
      quantity: 8,
      minQuantity: 3,
      unitPricePaise: 85000,
    ),
    InventoryItem(
      id: 'i4',
      businessId: 'ac',
      name: 'Capacitor 35uF',
      sku: 'AC-CAP-01',
      quantity: 2,
      minQuantity: 5,
      unitPricePaise: 22000,
    ),
    InventoryItem(
      id: 'i5',
      businessId: 'ac',
      name: 'Drain pipe 2m',
      sku: 'AC-DRN-02',
      quantity: 1,
      minQuantity: 3,
      unitPricePaise: 15000,
    ),
  ];
  static List<Expense> expenses(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    return [
      Expense(
        id: 'e1',
        businessId: 'ro',
        title: 'Technician fuel allowance',
        category: 'Travel',
        amountPaise: 45000,
        recordedAt: today.subtract(const Duration(days: 2)),
      ),
      Expense(
        id: 'e2',
        businessId: 'ro',
        title: 'Filter stock restock',
        category: 'Parts',
        amountPaise: 120000,
        recordedAt: today.subtract(const Duration(days: 5)),
      ),
      Expense(
        id: 'e3',
        businessId: 'ac',
        title: 'Refrigerant canister',
        category: 'Parts',
        amountPaise: 180000,
        recordedAt: today.subtract(const Duration(days: 3)),
      ),
    ];
  }

  static List<AmcContract> amcContracts(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    return [
      AmcContract(
        id: 'a1',
        businessId: 'ro',
        customerId: 'c1',
        serviceId: 's1',
        annualPricePaise: 299900,
        nextDueAt: today.add(const Duration(days: 3)),
      ),
      AmcContract(
        id: 'a2',
        businessId: 'ac',
        customerId: 'c5',
        serviceId: 's4',
        annualPricePaise: 349900,
        nextDueAt: today.add(const Duration(days: 5)),
      ),
    ];
  }

  static List<Job> jobs(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final list = <Job>[];
    for (final business in businesses) {
      final cs = customers.where((c) => c.businessId == business.id).toList();
      final ss = services.where((s) => s.businessId == business.id).toList();
      final ts = technicians.where((t) => t.businessId == business.id).toList();
      for (var i = 0; i < 5; i++) {
        final service = ss[i % ss.length];
        final status = [
          JobStatus.requested,
          JobStatus.confirmed,
          JobStatus.assigned,
          JobStatus.inProgress,
          JobStatus.completed,
        ][i];
        final at = today.add(Duration(hours: 9 + i * 2));
        list.add(
          Job(
            id: '${business.id.toUpperCase()}-${1041 + i}',
            businessId: business.id,
            customerId: cs[i % cs.length].id,
            serviceId: service.id,
            scheduledAt: at,
            amount: service.price,
            status: status,
            technicianId: i >= 2 ? ts[(i - 2) % ts.length].id : null,
            invoiceNumber: i == 4
                ? '${business.id.toUpperCase()}-INV-0001'
                : null,
            events: [
              JobEvent(
                at.subtract(const Duration(days: 1)),
                'Demo booking created',
              ),
              JobEvent(at, status.label),
            ],
          ),
        );
      }
      for (var i = 1; i <= 20; i++) {
        final service = ss[i % ss.length];
        final at = today
            .subtract(Duration(days: i))
            .add(const Duration(hours: 12));
        list.add(
          Job(
            id: '${business.id.toUpperCase()}-${1000 + i}',
            businessId: business.id,
            customerId: cs[i % cs.length].id,
            serviceId: service.id,
            scheduledAt: at,
            amount: service.price,
            collected: service.price,
            status: JobStatus.paid,
            technicianId: ts[i % ts.length].id,
            paidAt: at,
            invoiceNumber:
                '${business.id.toUpperCase()}-INV-${(i + 1).toString().padLeft(4, '0')}',
            events: [JobEvent(at, 'Service completed · payment recorded')],
          ),
        );
      }
    }
    return list;
  }
}
