import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../shared/data/demo_store.dart';
import '../../shared/domain/models.dart';
import '../../core/theme/design_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/components.dart';
import '../../l10n/strings.dart';
import '../bookings/booking_form.dart';
import '../bookings/bookings_page.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(demoProvider);
    final now = DateTime.now();
    final jobs = state.tenantJobs;
    final today =
        jobs
            .where(
              (j) =>
                  sameDay(j.scheduledAt, now) &&
                  j.status != JobStatus.cancelled,
            )
            .toList()
          ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    final unassigned = jobs
        .where((j) => j.technicianId == null && !j.status.terminal)
        .length;
    final collected = jobs
        .where(
          (j) => j.paidAt?.month == now.month && j.paidAt?.year == now.year,
        )
        .fold(0, (sum, j) => sum + j.collected);
    final outstanding = jobs
        .where((j) => j.status == JobStatus.completed)
        .fold(0, (sum, j) => sum + j.amount - j.collected);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeading(
          tr(context, 'Welcome back, Nitin'),
          tr(context, 'Your business, at a glance.'),
          action: FilledButton.icon(
            onPressed: () => showBookingForm(context),
            icon: const Icon(Icons.add, size: 18),
            label: Text(tr(context, 'New booking')),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Row(
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 15,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Text(dayLabel(now)),
              const Spacer(),
              Text(
                'All amounts in INR',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        LayoutBuilder(
          builder: (context, c) {
            final columns = c.maxWidth < 340
                ? 1
                : c.maxWidth < 900
                ? 2
                : 4;
            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                MetricCard(
                  width: (c.maxWidth - (columns - 1) * 16) / columns,
                  title: "Today's bookings",
                  value: '${today.length}',
                  note: 'Scheduled for today',
                  icon: Icons.calendar_month_outlined,
                  onTap: () => context.go('/bookings?filter=today'),
                ),
                MetricCard(
                  width: (c.maxWidth - (columns - 1) * 16) / columns,
                  title: 'Pending assignments',
                  value: '$unassigned',
                  note: 'Ready for your attention',
                  icon: Icons.assignment_ind_outlined,
                  onTap: () => context.go('/bookings?filter=unassigned'),
                  amber: true,
                ),
                MetricCard(
                  width: (c.maxWidth - (columns - 1) * 16) / columns,
                  title: 'Monthly collection',
                  value: money(collected),
                  note: 'Recorded demo payments',
                  icon: Icons.account_balance_wallet_outlined,
                  onTap: () => context.go('/bookings?filter=month'),
                ),
                MetricCard(
                  width: (c.maxWidth - (columns - 1) * 16) / columns,
                  title: 'Outstanding',
                  value: money(outstanding),
                  note: 'Completed, awaiting payment',
                  icon: Icons.receipt_long_outlined,
                  onTap: () => context.go('/bookings?filter=outstanding'),
                  amber: true,
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, c) {
            final chart = RevenueChart(jobs: jobs);
            final attention = _Attention(state: state);
            return c.maxWidth >= 1000
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 7, child: chart),
                      const SizedBox(width: 24),
                      Expanded(flex: 4, child: attention),
                    ],
                  )
                : Column(
                    children: [chart, const SizedBox(height: 24), attention],
                  );
          },
        ),
        const SizedBox(height: 28),
        Row(
          children: [
            Expanded(
              child: Text(
                "Today's schedule",
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            TextButton(
              onPressed: () => context.go('/bookings?filter=today'),
              child: const Text('View all bookings →'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        JobList(jobs: today, state: state),
        const SizedBox(height: 24),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Recent activity',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              ..._recent(state).map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: 18,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(item)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<String> _recent(DemoState state) {
    final jobs = [...state.tenantJobs]
      ..sort((a, b) => b.events.last.at.compareTo(a.events.last.at));
    return jobs
        .take(4)
        .map(
          (j) =>
              '${state.customer(j.customerId).name} · ${j.events.last.message}',
        )
        .toList();
  }
}

class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.width,
    required this.title,
    required this.value,
    required this.note,
    required this.icon,
    required this.onTap,
    this.amber = false,
  });
  final double width;
  final String title, value, note;
  final IconData icon;
  final VoidCallback onTap;
  final bool amber;
  @override
  Widget build(BuildContext context) {
    final compact = width < 220;
    final color = amber
        ? const Color(0xffb45309)
        : Theme.of(context).colorScheme.primary;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: width,
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
          border: Border.all(color: Theme.of(context).dividerColor),
          boxShadow: AppTokens.shadowSm(dark: dark),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppTokens.radiusLg),
            child: Padding(
              padding: EdgeInsets.all(compact ? 16 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (compact) ...[
                    Icon(icon, size: 20, color: color),
                    const SizedBox(height: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 34),
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ] else
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: .08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(icon, size: 18, color: color),
                        ),
                      ],
                    ),
                  SizedBox(height: compact ? 8 : 16),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      style: compact
                          ? Theme.of(context).textTheme.headlineMedium
                          : Theme.of(context).textTheme.headlineLarge,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (compact)
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 34),
                      child: Text(
                        note,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    )
                  else
                    Text(note, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RevenueChart extends StatelessWidget {
  const RevenueChart({required this.jobs, super.key});
  final List<Job> jobs;
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final days = List.generate(
      7,
      (i) => DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: 6 - i)),
    );
    final values = days
        .map(
          (day) =>
              jobs
                  .where((j) => j.paidAt != null && sameDay(j.paidAt!, day))
                  .fold(0, (sum, j) => sum + j.collected) /
              100,
        )
        .toList();
    final total = (values.fold(0.0, (a, b) => a + b) * 100).round();
    final primary = Theme.of(context).colorScheme.primary;
    return Semantics(
      label:
          'Daily collections for the last seven days. Total ${money(total)}.',
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Collection trend',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const Text('Last 7 days', style: TextStyle(fontSize: 11)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              money(total),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 4),
            const Text(
              'Based on recorded demo payments',
              style: TextStyle(fontSize: 11),
            ),
            const SizedBox(height: 28),
            SizedBox(
              height: 180,
              child: LineChart(
                LineChartData(
                  minY: 0,
                  minX: 0,
                  maxX: 6,
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: Theme.of(context).dividerColor,
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        interval: 1,
                        getTitlesWidget: (v, meta) => Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(
                            [
                              'Mon',
                              'Tue',
                              'Wed',
                              'Thu',
                              'Fri',
                              'Sat',
                              'Sun',
                            ][days[v.toInt().clamp(0, 6)].weekday - 1],
                            style: const TextStyle(fontSize: 10),
                          ),
                        ),
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: List.generate(
                        7,
                        (i) => FlSpot(i.toDouble(), values[i]),
                      ),
                      color: primary,
                      barWidth: 3,
                      isCurved: false,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: primary.withValues(alpha: .07),
                      ),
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
}

class _Attention extends StatelessWidget {
  const _Attention({required this.state});
  final DemoState state;
  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Keep things moving',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        const Text(
          'A little attention goes a long way.',
          style: TextStyle(fontSize: 12),
        ),
        const SizedBox(height: 20),
        _item(
          context,
          Icons.groups_outlined,
          '${state.activeTenantTechnicians.length} active technicians',
          'See availability and assignments',
          () => context.go('/team'),
        ),
        _item(
          context,
          Icons.inventory_2_outlined,
          '${state.tenantInventory.where((i) => i.isLow).length} parts running low',
          'Manage stock and parts usage',
          () => context.go('/reports'),
        ),
        _item(
          context,
          Icons.event_repeat_outlined,
          '${state.tenantAmc.where((a) => a.active).length} active AMC contracts',
          'Review upcoming renewals',
          () => context.go('/reports'),
        ),
      ],
    ),
  );
  Widget _item(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    VoidCallback tap,
  ) => InkWell(
    onTap: tap,
    borderRadius: BorderRadius.circular(12),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, size: 18),
        ],
      ),
    ),
  );
}
