import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/data/demo_store.dart';
import '../../shared/domain/models.dart';
import '../../core/theme/design_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/editor_dialog.dart';
import '../bookings/booking_form.dart';

Future<void> showJobDetail(BuildContext context, String id) => showDialog<void>(
  context: context,
  builder: (_) => JobDetail(id: id),
);

class JobDetail extends ConsumerWidget {
  const JobDetail({required this.id, super.key});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(demoProvider);
    final matches = state.visibleJobs.where((j) => j.id == id);
    if (matches.isEmpty) {
      return const AlertDialog(
        content: Text('This job is no longer available.'),
      );
    }
    final job = matches.first;
    final customer = state.customer(job.customerId);
    final service = state.service(job.serviceId);
    final store = ref.read(demoProvider.notifier);
    void move(JobStatus status, {String? technicianId, int? quote}) {
      try {
        store.transition(id, status, technicianId: technicianId, quote: quote);
      } catch (e) {
        inform(
          context,
          e is StateError
              ? e.message.toString()
              : 'Action failed. Please retry.',
        );
      }
    }

    final next = switch (job.status) {
      JobStatus.requested => JobStatus.confirmed,
      JobStatus.confirmed => JobStatus.assigned,
      JobStatus.assigned => JobStatus.accepted,
      JobStatus.accepted => JobStatus.inspecting,
      JobStatus.inspecting => JobStatus.quoted,
      JobStatus.quoted => JobStatus.approved,
      JobStatus.approved => JobStatus.inProgress,
      JobStatus.inProgress => JobStatus.completed,
      _ => null,
    };
    final labels = <JobStatus, String>{
      JobStatus.confirmed: 'Confirm booking',
      JobStatus.assigned: 'Assign technician',
      JobStatus.accepted: 'Accept assignment',
      JobStatus.inspecting: 'Start inspection',
      JobStatus.quoted: 'Send quotation',
      JobStatus.approved: 'Approve quotation',
      JobStatus.inProgress: 'Start service',
      JobStatus.completed: 'Complete service',
    };
    final expected = job.status == JobStatus.quoted
        ? 'Customer'
        : job.status == JobStatus.requested || job.status == JobStatus.confirmed
        ? 'Owner'
        : 'Technician';
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 800),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 12, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      id,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close job details',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      service.name,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 12),
                    StatusPill(job.status),
                    const SizedBox(height: 16),
                    ServiceProgressTimeline(status: job.status),
                    const SizedBox(height: 20),
                    _line(
                      context,
                      Icons.person_outline,
                      customer.name,
                      '${customer.phone} · ${customer.area}',
                    ),
                    _line(
                      context,
                      Icons.calendar_today_outlined,
                      dayLabel(job.scheduledAt),
                      '${timeLabel(job.scheduledAt)} · ${service.minutes} minutes',
                    ),
                    _line(
                      context,
                      Icons.handyman_outlined,
                      state.technicianName(job.technicianId),
                      'Assigned technician',
                    ),
                    const Divider(height: 32),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            job.invoiceNumber ?? 'Service estimate',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        Text(
                          money(job.amount),
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ],
                    ),
                    if (job.invoiceNumber != null) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: job.amount == 0
                                ? 0
                                : (job.collected / job.amount).clamp(0.0, 1.0),
                            minHeight: 7,
                            color: context.ssColors.success,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Collected ${money(job.collected)} · Outstanding ${money(job.amount - job.collected)}',
                          style: const TextStyle(
                            fontFeatures: AppTokens.tabularFeatures,
                          ),
                        ),
                      ),
                    ],
                    if (job.quoteNote != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Quote note: ${job.quoteNote!}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    const SizedBox(height: 24),
                    if (next != null &&
                        JobFlow.roleCanMove(state.role, job.status, next))
                      FilledButton.icon(
                        icon: const Icon(Icons.arrow_forward, size: 18),
                        label: Text(labels[next]!),
                        onPressed: () async {
                          if (next == JobStatus.assigned) {
                            final technician = await showDialog<String>(
                              context: context,
                              builder: (context) => SimpleDialog(
                                title: const Text('Assign a technician'),
                                children: state.activeTenantTechnicians.map((
                                  t,
                                ) {
                                  final available = store
                                      .isTechnicianAvailableForJob(id, t.id);
                                  final activeCount = state.tenantJobs
                                      .where(
                                        (j) =>
                                            j.technicianId == t.id &&
                                            !j.status.terminal &&
                                            j.status != JobStatus.completed,
                                      )
                                      .length;
                                  return SimpleDialogOption(
                                    onPressed: available
                                        ? () => Navigator.pop(context, t.id)
                                        : null,
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${t.name} · ${t.specialty}',
                                              style: TextStyle(
                                                color: available
                                                    ? null
                                                    : Theme.of(context)
                                                          .colorScheme
                                                          .onSurfaceVariant,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            available
                                                ? '$activeCount active'
                                                : 'Slot busy',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: available
                                                  ? Theme.of(context)
                                                        .colorScheme
                                                        .primary
                                                  : Theme.of(context)
                                                        .colorScheme
                                                        .error,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            );
                            if (technician != null && context.mounted) {
                              move(next, technicianId: technician);
                            }
                          } else if (next == JobStatus.quoted) {
                            await editRecord(
                              context,
                              title: 'Send quotation',
                              fields: [
                                EditorField(
                                  'Amount in rupees',
                                  initial: (job.amount / 100).toStringAsFixed(
                                    2,
                                  ),
                                  numeric: true,
                                ),
                                EditorField(
                                  'Inspection note (optional)',
                                  initial: job.quoteNote ?? '',
                                ),
                              ],
                              button: 'Send for approval',
                              onSave: (v) {
                                final amount = parseMoney(v[0]);
                                if (amount == null || amount <= 0) {
                                  throw StateError(
                                    'Enter a positive amount with up to two decimals.',
                                  );
                                }
                                final note = v[1].trim();
                                store.transition(
                                  id,
                                  next,
                                  quote: amount,
                                  quoteNote: note.isEmpty ? null : note,
                                );
                              },
                            );
                          } else {
                            move(next);
                          }
                        },
                      )
                    else if (next != null)
                      Panel(
                        padding: 16,
                        child: Text(
                          'Next: ${labels[next]}. Switch to the $expected demo role to continue${expected == 'Technician'
                              ? ' as ${state.technicianName(job.technicianId)}'
                              : expected == 'Customer'
                              ? ' as ${customer.name}'
                              : ''}.',
                        ),
                      ),
                    if (job.status == JobStatus.completed &&
                        (state.role == DemoRole.owner ||
                            state.role == DemoRole.technician))
                      FilledButton.icon(
                        onPressed: () {
                          final requestId = DateTime.now()
                              .microsecondsSinceEpoch
                              .toString();
                          editRecord(
                            context,
                            title: 'Record demo payment',
                            fields: [
                              EditorField(
                                'Amount in rupees',
                                initial: ((job.amount - job.collected) / 100)
                                    .toStringAsFixed(2),
                                numeric: true,
                              ),
                            ],
                            button: 'Record payment',
                            onSave: (v) {
                              final amount = parseMoney(v[0]);
                              if (amount == null) {
                                throw StateError(
                                  'Enter a valid monetary amount.',
                                );
                              }
                              store.recordPayment(id, amount, requestId);
                            },
                          );
                        },
                        icon: const Icon(Icons.payments_outlined),
                        label: const Text('Record payment'),
                      ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (job.status == JobStatus.quoted &&
                            state.role == DemoRole.customer)
                          TextButton(
                            onPressed: () => move(JobStatus.inspecting),
                            child: const Text('Reject quotation'),
                          ),
                        if (job.status == JobStatus.assigned &&
                            state.role == DemoRole.technician)
                          TextButton(
                            onPressed: () => move(JobStatus.confirmed),
                            child: const Text('Decline assignment'),
                          ),
                        if (state.role == DemoRole.owner &&
                            (job.status == JobStatus.requested ||
                                job.status == JobStatus.confirmed))
                          TextButton(
                            onPressed: () =>
                                showBookingForm(context, reschedule: job),
                            child: const Text('Reschedule'),
                          ),
                        if (JobFlow.roleCanMove(
                          state.role,
                          job.status,
                          JobStatus.cancelled,
                        ))
                          TextButton(
                            onPressed: () async {
                              if (await confirmAction(
                                    context,
                                    'Cancel this booking?',
                                    'The demo booking will be marked as cancelled. This cannot be undone.',
                                  ) &&
                                  context.mounted) {
                                move(JobStatus.cancelled);
                              }
                            },
                            child: Text(
                              'Cancel booking',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const Divider(height: 32),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Notes & attachments (${job.attachments.length})',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        if (state.role == DemoRole.owner ||
                            state.role == DemoRole.technician)
                          TextButton.icon(
                            onPressed: () => editRecord(
                              context,
                              title: 'Add note or attachment',
                              fields: const [
                                EditorField('Description'),
                                EditorField(
                                  'Type (note or photo)',
                                  initial: 'note',
                                ),
                              ],
                              button: 'Attach',
                              onSave: (v) => store.addJobAttachment(
                                id,
                                v[0],
                                kind: v[1].trim().isEmpty
                                    ? 'note'
                                    : v[1].trim(),
                              ),
                            ),
                            icon: const Icon(Icons.attach_file, size: 16),
                            label: const Text('Add'),
                          ),
                      ],
                    ),
                    if (job.attachments.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6, bottom: 8),
                        child: Text(
                          'No inspection notes or photo references yet.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      )
                    else
                      for (final att in job.attachments)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Row(
                            children: [
                              Icon(
                                att.kind.toLowerCase().contains('photo')
                                    ? Icons.photo_outlined
                                    : Icons.sticky_note_2_outlined,
                                size: 16,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${att.label} · ${att.addedBy}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                    const Divider(height: 32),
                    Text(
                      'Activity timeline',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    for (final event in job.events.reversed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.check_circle_outline,
                              size: 18,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(event.message),
                                  Text(
                                    '${dayLabel(event.at)} · ${timeLabel(event.at)}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    const Text(
                      'Local demo only · no messages or money are sent.',
                      style: TextStyle(fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _line(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Row(
      children: [
        Icon(
          icon,
          size: 20,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 3),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    ),
  );
}
