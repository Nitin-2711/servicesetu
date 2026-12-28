import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/data/demo_store.dart';
import '../../shared/domain/models.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/components.dart';
import '../jobs/job_detail.dart';
import 'booking_form.dart';
import 'bookings_calendar.dart';

class BookingsPage extends ConsumerStatefulWidget {
  const BookingsPage({super.key, this.filter = 'all', this.query = ''});
  final String filter, query;
  @override
  ConsumerState<BookingsPage> createState() => _BookingsPageState();
}

class _BookingsPageState extends ConsumerState<BookingsPage> {
  late String filter = widget.filter;
  late final search = TextEditingController(text: widget.query);
  bool ascending = true;
  bool calendarView = false;
  @override
  void didUpdateWidget(BookingsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filter != widget.filter) filter = widget.filter;
    if (oldWidget.query != widget.query) search.text = widget.query;
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(demoProvider);
    final now = DateTime.now();
    final jobs =
        state.visibleJobs.where((j) {
          final term = search.text.toLowerCase();
          final matches =
              '${j.id} ${state.customer(j.customerId).name} ${state.service(j.serviceId).name}'
                  .toLowerCase()
                  .contains(term);
          final include = switch (filter) {
            'today' =>
              sameDay(j.scheduledAt, now) && j.status != JobStatus.cancelled,
            'month' =>
              j.collected > 0 &&
                  j.paidAt?.month == now.month &&
                  j.paidAt?.year == now.year,
            'unassigned' => j.technicianId == null && !j.status.terminal,
            'outstanding' =>
              j.status == JobStatus.completed && j.collected < j.amount,
            'paid' => j.collected > 0,
            'active' => !j.status.terminal && j.status != JobStatus.completed,
            _ => true,
          };
          return matches && include;
        }).toList()..sort(
          (a, b) => ascending
              ? a.scheduledAt.compareTo(b.scheduledAt)
              : b.scheduledAt.compareTo(a.scheduledAt),
        );
    final title = state.role == DemoRole.technician
        ? 'My jobs'
        : state.role == DemoRole.customer
        ? 'My bookings'
        : 'Bookings';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeading(
          title,
          '${jobs.length} records · Every service, from request to resolution.',
          action:
              state.role == DemoRole.owner || state.role == DemoRole.customer
              ? FilledButton.icon(
                  onPressed: () => showBookingForm(context),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('New booking'),
                )
              : null,
        ),
        if (state.role == DemoRole.technician ||
            state.role == DemoRole.customer)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              'Viewing as ${state.role == DemoRole.customer ? state.customer(state.customerIdentity).name : state.technicianName(state.technicianIdentity)}. Use the identity selector above to explore other demo accounts.',
            ),
          ),
        TextField(
          controller: search,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'Search by customer, service or booking ID',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final entry in const {
              'all': 'All bookings',
              'today': 'Today',
              'active': 'Active',
              'unassigned': 'Unassigned',
              'outstanding': 'Outstanding',
              'paid': 'Payments',
              'month': 'This month’s payments',
            }.entries)
              ChoiceChip(
                label: Text(entry.value),
                selected: filter == entry.key,
                onSelected: (_) => setState(() => filter = entry.key),
              ),
            ActionChip(
              avatar: Icon(
                ascending ? Icons.arrow_upward : Icons.arrow_downward,
                size: 16,
              ),
              label: const Text('Appointment date'),
              onPressed: () => setState(() => ascending = !ascending),
            ),
            ChoiceChip(
              avatar: Icon(
                calendarView ? Icons.calendar_month : Icons.view_list_outlined,
                size: 16,
              ),
              label: Text(calendarView ? 'Calendar view' : 'List view'),
              selected: calendarView,
              onSelected: (_) => setState(() => calendarView = !calendarView),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (calendarView)
          BookingsCalendarView(jobs: jobs, state: state)
        else
          JobList(jobs: jobs, state: state),
      ],
    );
  }
}

class JobList extends StatelessWidget {
  const JobList({super.key, required this.jobs, required this.state});
  final List<Job> jobs;
  final DemoState state;
  @override
  Widget build(BuildContext context) {
    if (jobs.isEmpty) {
      return const Panel(
        child: EmptyState(
          'No bookings found',
          'Try another filter or create a new booking.',
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 760) {
          return Card(
            child: Column(
              children: [
                for (final job in jobs)
                  InkWell(
                    onTap: () => showJobDetail(context, job.id),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              InitialAvatar(
                                state.customer(job.customerId).name,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      state.customer(job.customerId).name,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    Text(
                                      job.id,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(state.service(job.serviceId).name),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                '${dayLabel(job.scheduledAt)} · ${timeLabel(job.scheduledAt)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              StatusPill(job.status),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        }
        return Card(
          child: SizedBox(
            width: double.infinity,
            child: DataTable(
              dataRowMinHeight: 76,
              dataRowMaxHeight: 76,
              headingRowHeight: 48,
              horizontalMargin: 20,
              columnSpacing: 18,
              showCheckboxColumn: false,
              headingTextStyle: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              columns: const [
                DataColumn(label: Text('CUSTOMER / SERVICE')),
                DataColumn(label: Text('APPOINTMENT')),
                DataColumn(label: Text('TECHNICIAN')),
                DataColumn(label: Text('STATUS')),
                DataColumn(label: Text('AMOUNT'), numeric: true),
              ],
              rows: jobs
                  .map(
                    (job) => DataRow(
                      onSelectChanged: (_) => showJobDetail(context, job.id),
                      cells: [
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InitialAvatar(
                                state.customer(job.customerId).name,
                                size: 34,
                              ),
                              const SizedBox(width: 12),
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    state.customer(job.customerId).name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  Text(
                                    state.service(job.serviceId).name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        DataCell(
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(timeLabel(job.scheduledAt)),
                              Text(
                                dayLabel(job.scheduledAt),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        DataCell(
                          Text(
                            state.technicianName(job.technicianId),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        DataCell(StatusPill(job.status)),
                        DataCell(
                          Text(
                            money(job.amount),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                  )
                  .toList(),
            ),
          ),
        );
      },
    );
  }
}
