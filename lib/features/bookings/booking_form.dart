import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/data/demo_store.dart';
import '../../shared/domain/models.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/components.dart';

Future<void> showBookingForm(
  BuildContext context, {
  String? customerId,
  String? serviceId,
  DateTime? initialDate,
  TimeOfDay? initialTime,
  Job? reschedule,
}) => showDialog<void>(
  context: context,
  builder: (_) => BookingForm(
    customerId: customerId,
    serviceId: serviceId,
    initialDate: initialDate,
    initialTime: initialTime,
    reschedule: reschedule,
  ),
);

class BookingForm extends ConsumerStatefulWidget {
  const BookingForm({
    super.key,
    this.customerId,
    this.serviceId,
    this.initialDate,
    this.initialTime,
    this.reschedule,
  });
  final String? customerId;
  final String? serviceId;
  final DateTime? initialDate;
  final TimeOfDay? initialTime;
  final Job? reschedule;
  @override
  ConsumerState<BookingForm> createState() => _BookingFormState();
}

class _BookingFormState extends ConsumerState<BookingForm> {
  String? customerId, serviceId, error;
  late DateTime date;
  late TimeOfDay time;
  late final requestId = DateTime.now().microsecondsSinceEpoch.toString();
  bool submitted = false;
  @override
  void initState() {
    super.initState();
    final state = ref.read(demoProvider);
    final activeServices = state.activeTenantServices;
    final defaultServiceId = activeServices.isNotEmpty
        ? activeServices.first.id
        : state.tenantServices.first.id;
    customerId =
        widget.reschedule?.customerId ??
        widget.customerId ??
        state.customerIdentity;
    serviceId =
        widget.reschedule?.serviceId ?? widget.serviceId ?? defaultServiceId;
    date =
        widget.reschedule?.scheduledAt ??
        widget.initialDate ??
        DateTime.now().add(const Duration(days: 1));
    time = widget.reschedule != null
        ? TimeOfDay.fromDateTime(date)
        : widget.initialTime ?? const TimeOfDay(hour: 10, minute: 0);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(demoProvider);
    final service = state.service(serviceId!);
    return AlertDialog(
      title: Text(
        widget.reschedule == null ? 'Book a service' : 'Reschedule booking',
      ),
      content: SizedBox(
        width: 450,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                state.business.name,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField<String>(
                initialValue: customerId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Customer'),
                items: state.tenantCustomers
                    .where(
                      (c) =>
                          state.role != DemoRole.customer ||
                          c.id == state.customerIdentity,
                    )
                    .map(
                      (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
                    )
                    .toList(),
                onChanged: widget.reschedule != null
                    ? null
                    : (v) => setState(() => customerId = v),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: serviceId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Service'),
                items:
                    (widget.reschedule != null
                            ? state.tenantServices
                            : state.activeTenantServices)
                        .map(
                          (s) => DropdownMenuItem(
                            value: s.id,
                            child: Text(
                              s.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                onChanged: widget.reschedule != null
                    ? null
                    : (v) => setState(() => serviceId = v),
              ),
              const SizedBox(height: 16),
              Text(
                '${money(service.price)}  ·  ${service.minutes} minutes',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              const Text(
                'Final price is confirmed after inspection and your approval.',
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () async {
                  final now = DateTime.now();
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: date.isBefore(now) ? now : date,
                    firstDate: now,
                    lastDate: now.add(const Duration(days: 90)),
                  );
                  if (picked != null && mounted) setState(() => date = picked);
                },
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text(dayLabel(date)),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: time,
                  );
                  if (picked != null && mounted) setState(() => time = picked);
                },
                icon: const Icon(Icons.schedule, size: 18),
                label: Text(time.format(context)),
              ),
              const SizedBox(height: 12),
              const Text(
                'Working hours: 9 AM–6 PM · Bareilly\nLocal demonstration. No real appointment is sent.',
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: submitted ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: submitted
              ? null
              : () {
                  setState(() => submitted = true);
                  try {
                    final at = DateTime(
                      date.year,
                      date.month,
                      date.day,
                      time.hour,
                      time.minute,
                    );
                    final store = ref.read(demoProvider.notifier);
                    if (widget.reschedule != null) {
                      store.reschedule(widget.reschedule!.id, at);
                    } else {
                      store.createBooking(
                        customerId: customerId!,
                        serviceId: serviceId!,
                        at: at,
                        requestId: requestId,
                      );
                    }
                    Navigator.pop(context);
                    inform(
                      context,
                      widget.reschedule == null
                          ? 'Demo booking created. Open it to follow its progress.'
                          : 'Appointment rescheduled.',
                    );
                  } catch (e) {
                    setState(() {
                      submitted = false;
                      error = e is StateError
                          ? e.message.toString()
                          : 'Unable to save. Check your details and retry.';
                    });
                  }
                },
          child: Text(
            widget.reschedule == null ? 'Confirm booking' : 'Save appointment',
          ),
        ),
      ],
    );
  }
}
