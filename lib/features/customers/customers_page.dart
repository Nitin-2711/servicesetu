import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/components.dart';
import '../../core/widgets/editor_dialog.dart';
import '../../shared/data/demo_store.dart';
import '../bookings/booking_form.dart';
import '../bookings/bookings_page.dart';

class CustomersPage extends ConsumerStatefulWidget {
  const CustomersPage({super.key});
  @override
  ConsumerState<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends ConsumerState<CustomersPage> {
  String query = '';
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(demoProvider);
    final customers = state.tenantCustomers
        .where(
          (c) => '${c.name} ${c.phone} ${c.area}'.toLowerCase().contains(
            query.toLowerCase(),
          ),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeading(
          'Customers',
          'Good service starts with knowing your customers.',
          action: FilledButton.icon(
            onPressed: () => editRecord(
              context,
              title: 'Add customer',
              fields: const [
                EditorField('Full name'),
                EditorField('Mobile number', numeric: true),
                EditorField('Area'),
              ],
              onSave: (v) =>
                  ref.read(demoProvider.notifier).addCustomer(v[0], v[1], v[2]),
            ),
            icon: const Icon(Icons.person_add_alt, size: 18),
            label: const Text('Add customer'),
          ),
        ),
        TextField(
          onChanged: (v) => setState(() => query = v),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Search name, phone or area',
          ),
        ),
        const SizedBox(height: 20),
        if (customers.isEmpty)
          const EmptyState(
            'No customers found',
            'Try another search or add your first customer.',
          ),
        for (final customer in customers)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: InitialAvatar(customer.name, size: 44),
                title: Text(
                  customer.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                subtitle: Text(
                  '${customer.phone}\n${customer.area} · ${state.tenantJobs.where((j) => j.customerId == customer.id).length} bookings',
                ),
                isThreeLine: true,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Book for ${customer.name}',
                      onPressed: () =>
                          showBookingForm(context, customerId: customer.id),
                      icon: const Icon(Icons.calendar_today_outlined, size: 20),
                    ),
                    IconButton(
                      tooltip: 'Edit ${customer.name}',
                      onPressed: () => editRecord(
                        context,
                        title: 'Edit customer',
                        fields: [
                          EditorField('Full name', initial: customer.name),
                          EditorField(
                            'Mobile number',
                            initial: customer.phone,
                            numeric: true,
                          ),
                          EditorField('Area', initial: customer.area),
                        ],
                        onSave: (v) => ref
                            .read(demoProvider.notifier)
                            .updateCustomer(customer.id, v[0], v[1], v[2]),
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 20),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (context) => Dialog(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 650,
                        maxHeight: 700,
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${customer.name} · History',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Close history',
                                  onPressed: () => Navigator.pop(context),
                                  icon: const Icon(Icons.close),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            JobList(
                              jobs: state.tenantJobs
                                  .where((j) => j.customerId == customer.id)
                                  .toList(),
                              state: state,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
