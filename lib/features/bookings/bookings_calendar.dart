import 'package:flutter/material.dart';

import '../../core/utils/format.dart';
import '../../core/widgets/components.dart';
import '../../shared/data/demo_store.dart';
import '../../shared/domain/models.dart';
import '../jobs/job_detail.dart';
import 'booking_form.dart';

class BookingsCalendarView extends StatefulWidget {
  const BookingsCalendarView({
    super.key,
    required this.jobs,
    required this.state,
  });

  final List<Job> jobs;
  final DemoState state;

  @override
  State<BookingsCalendarView> createState() => _BookingsCalendarViewState();
}

class _BookingsCalendarViewState extends State<BookingsCalendarView> {
  late DateTime selectedDay;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    selectedDay = DateTime(now.year, now.month, now.day);
  }

  DateTime get _weekStart =>
      selectedDay.subtract(Duration(days: selectedDay.weekday - 1));

  void _shiftDays(int days) {
    setState(() {
      selectedDay = selectedDay.add(Duration(days: days));
    });
  }

  void _goToday() {
    final now = DateTime.now();
    setState(() {
      selectedDay = DateTime(now.year, now.month, now.day);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final weekStart = _weekStart;
    final weekDays = List.generate(7, (i) => weekStart.add(Duration(days: i)));
    final dayJobs =
        widget.jobs.where((j) => sameDay(j.scheduledAt, selectedDay)).toList()
          ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    final canBook =
        state.role == DemoRole.owner || state.role == DemoRole.customer;
    final now = DateTime.now();
    final isPastDay = selectedDay.isBefore(
      DateTime(now.year, now.month, now.day),
    );
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Panel(
          padding: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Previous week',
                    onPressed: () => _shiftDays(-7),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Text(
                      dayLabel(selectedDay),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  TextButton(onPressed: _goToday, child: const Text('Today')),
                  IconButton(
                    tooltip: 'Next week',
                    onPressed: () => _shiftDays(7),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final day in weekDays) _dayChip(context, day),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (dayJobs.isEmpty)
          Panel(
            child: Column(
              children: [
                EmptyState(
                  'No bookings on ${dayLabel(selectedDay)}',
                  canBook && !isPastDay
                      ? 'Pick a time slot below to schedule a service.'
                      : 'Choose another day in the week strip above.',
                ),
                if (canBook && !isPastDay) ...[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => showBookingForm(
                      context,
                      initialDate: selectedDay,
                      initialTime: const TimeOfDay(hour: 10, minute: 0),
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Book 10:00 AM'),
                  ),
                ],
              ],
            ),
          )
        else
          Card(
            child: Column(
              children: [
                for (var i = 0; i < dayJobs.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  _jobTile(context, dayJobs[i], state),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _dayChip(BuildContext context, DateTime day) {
    final selected = sameDay(day, selectedDay);
    final count = widget.jobs
        .where(
          (j) => sameDay(j.scheduledAt, day) && j.status != JobStatus.cancelled,
        )
        .length;
    final theme = Theme.of(context);
    final label = dayLabel(day).split(',').first;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => selectedDay = day),
        child: Container(
          width: 72,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: selected
                ? theme.colorScheme.primary
                : theme.colorScheme.surfaceContainerHighest.withValues(
                    alpha: .45,
                  ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? theme.colorScheme.onPrimary
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${day.day}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: selected ? theme.colorScheme.onPrimary : null,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                count == 0 ? '—' : '$count job${count == 1 ? '' : 's'}',
                style: TextStyle(
                  fontSize: 10,
                  color: selected
                      ? theme.colorScheme.onPrimary.withValues(alpha: .9)
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _jobTile(BuildContext context, Job job, DemoState state) {
    final service = state.service(job.serviceId);
    final customer = state.customer(job.customerId);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      onTap: () => showJobDetail(context, job.id),
      leading: SizedBox(
        width: 68,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              timeLabel(job.scheduledAt),
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(
              '${service.minutes} min',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      title: Text('${customer.name} · ${service.name}'),
      subtitle: Text(
        '${job.id} · ${state.technicianName(job.technicianId)}',
        overflow: TextOverflow.ellipsis,
      ),
      trailing: StatusPill(job.status),
    );
  }
}
