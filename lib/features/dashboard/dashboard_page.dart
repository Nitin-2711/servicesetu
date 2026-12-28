import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/design_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/components.dart';
import '../../l10n/strings.dart';
import '../../shared/data/demo_store.dart';
import '../../shared/domain/models.dart';
import '../bookings/booking_form.dart';
import '../jobs/job_detail.dart';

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
    final lowStock = state.tenantInventory.where((i) => i.isLow).length;
    final activeAmc = state.tenantAmc.where((a) => a.active).length;

    final hero = _EmeraldHeroCard(
      collected: collected,
      outstanding: outstanding,
      todayCount: today.length,
      onNewBooking: () => showBookingForm(context),
      onViewBookings: () => context.go('/bookings?filter=today'),
      onViewReports: () => context.go('/reports'),
    );

    final chart = RevenueChart(jobs: jobs);
    final pulse = _OperationalPulse(
      state: state,
      unassigned: unassigned,
      outstanding: outstanding,
      lowStock: lowStock,
      activeAmc: activeAmc,
    );
    final teamStack = _TechnicianAvailabilityCard(state: state);
    final timeline = _TodayTimeline(today: today, state: state);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeading(
          tr(context, 'Welcome back, Nitin'),
          '${state.business.name} · ${dayLabel(now)} · All amounts in INR',
          action: FilledButton.icon(
            onPressed: () {
              HapticFeedback.selectionClick();
              showBookingForm(context);
            },
            icon: const Icon(Icons.add, size: 18),
            label: Text(tr(context, 'New booking')),
          ),
        ),
        LayoutBuilder(
          builder: (context, c) {
            if (c.maxWidth >= 1040) {
              return Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 7,
                        child: Column(
                          children: [hero, const SizedBox(height: 20), chart],
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        flex: 5,
                        child: Column(
                          children: [
                            teamStack,
                            const SizedBox(height: 20),
                            pulse,
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  timeline,
                ],
              );
            }
            return Column(
              children: [
                hero,
                const SizedBox(height: 16),
                pulse,
                const SizedBox(height: 16),
                chart,
                const SizedBox(height: 16),
                teamStack,
                const SizedBox(height: 16),
                timeline,
              ],
            );
          },
        ),
      ],
    );
  }
}

class _EmeraldHeroCard extends StatelessWidget {
  const _EmeraldHeroCard({
    required this.collected,
    required this.outstanding,
    required this.todayCount,
    required this.onNewBooking,
    required this.onViewBookings,
    required this.onViewReports,
  });

  final int collected;
  final int outstanding;
  final int todayCount;
  final VoidCallback onNewBooking;
  final VoidCallback onViewBookings;
  final VoidCallback onViewReports;

  @override
  Widget build(BuildContext context) {
    final ext =
        Theme.of(context).extension<ServiceSetuColors>() ??
        ServiceSetuColors.light;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [ext.heroStart, ext.heroEnd],
        ),
        borderRadius: BorderRadius.circular(AppTokens.radiusXl),
        boxShadow: AppTokens.shadowMd(dark: dark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              const Text(
                'Monthly collections',
                style: TextStyle(
                  color: Color(0xd9ffffff),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: ext.highlight,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$todayCount scheduled today',
                  style: const TextStyle(
                    color: AppTokens.primaryDark,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TweenAnimationBuilder<int>(
            tween: IntTween(
              begin: reduceMotion ? collected : 0,
              end: collected,
            ),
            duration: reduceMotion ? Duration.zero : AppTokens.counter,
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                money(value),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 36,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1.4,
                  height: 1.1,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Outstanding to collect: ${money(outstanding)}',
            style: const TextStyle(color: Color(0xccffffff), fontSize: 12),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _HeroActionButton(
                icon: Icons.calendar_month_outlined,
                label: 'Today',
                onTap: onViewBookings,
                filled: true,
              ),
              _HeroActionButton(
                icon: Icons.bar_chart_outlined,
                label: 'Reports',
                onTap: onViewReports,
              ),
              _HeroActionButton(
                icon: Icons.add_circle_outline,
                label: 'Quick book',
                onTap: onNewBooking,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroActionButton extends StatefulWidget {
  const _HeroActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool filled;

  @override
  State<_HeroActionButton> createState() => _HeroActionButtonState();
}

class _HeroActionButtonState extends State<_HeroActionButton> {
  bool pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedScale(
      scale: pressed && !reduceMotion ? 0.96 : 1,
      duration: AppTokens.press,
      child: Material(
        color: widget.filled
            ? Colors.white
            : Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            widget.onTap();
          },
          onHighlightChanged: (v) => setState(() => pressed = v),
          borderRadius: BorderRadius.circular(AppTokens.radiusSm),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  widget.icon,
                  size: 16,
                  color: widget.filled ? AppTokens.primaryDark : Colors.white,
                ),
                const SizedBox(width: 6),
                Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: widget.filled ? AppTokens.primaryDark : Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TechnicianAvailabilityCard extends StatelessWidget {
  const _TechnicianAvailabilityCard({required this.state});
  final DemoState state;

  @override
  Widget build(BuildContext context) {
    final techs = state.activeTenantTechnicians;
    final theme = Theme.of(context);
    final ext = theme.extension<ServiceSetuColors>() ?? ServiceSetuColors.light;

    return Panel(
      padding: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Technician availability',
                  style: theme.textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: () => context.go('/team'),
                child: const Text('Team →'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Overlapping avatar stack
          SizedBox(
            height: 40,
            child: Stack(
              children: [
                for (var i = 0; i < techs.take(4).length; i++)
                  Positioned(
                    left: i * 26.0,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: theme.colorScheme.surface,
                          width: 2,
                        ),
                      ),
                      child: InitialAvatar(techs[i].name, size: 36),
                    ),
                  ),
                Positioned(
                  left: (techs.take(4).length * 26.0) + 18,
                  top: 10,
                  child: Text(
                    '${techs.length} active on roster',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (final t in techs.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.name, style: theme.textTheme.titleSmall),
                        Text(
                          t.specialty,
                          style: theme.textTheme.bodySmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Builder(
                    builder: (context) {
                      final active = state.tenantJobs
                          .where(
                            (j) =>
                                j.technicianId == t.id &&
                                !j.status.terminal &&
                                j.status != JobStatus.completed,
                          )
                          .length;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: ext.mintSurface,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          active == 0 ? 'Available' : '$active active',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _OperationalPulse extends StatelessWidget {
  const _OperationalPulse({
    required this.state,
    required this.unassigned,
    required this.outstanding,
    required this.lowStock,
    required this.activeAmc,
  });

  final DemoState state;
  final int unassigned;
  final int outstanding;
  final int lowStock;
  final int activeAmc;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Panel(
      padding: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Needs attention', style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, c) {
              final tileWidth = c.maxWidth < 260
                  ? c.maxWidth
                  : (c.maxWidth - 12) / 2;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _PulseTile(
                    width: tileWidth,
                    label: 'Unassigned',
                    value: '$unassigned',
                    icon: Icons.assignment_ind_outlined,
                    amber: unassigned > 0,
                    onTap: () => context.go('/bookings?filter=unassigned'),
                  ),
                  _PulseTile(
                    width: tileWidth,
                    label: 'Outstanding',
                    value: money(outstanding),
                    icon: Icons.receipt_long_outlined,
                    amber: outstanding > 0,
                    onTap: () => context.go('/bookings?filter=outstanding'),
                  ),
                  _PulseTile(
                    width: tileWidth,
                    label: 'Low stock',
                    value: '$lowStock',
                    icon: Icons.inventory_2_outlined,
                    amber: lowStock > 0,
                    onTap: () => context.go('/reports'),
                  ),
                  _PulseTile(
                    width: tileWidth,
                    label: 'Active AMC',
                    value: '$activeAmc',
                    icon: Icons.event_repeat_outlined,
                    amber: false,
                    onTap: () => context.go('/reports'),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PulseTile extends StatefulWidget {
  const _PulseTile({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
    required this.amber,
    required this.onTap,
  });

  final double width;
  final String label, value;
  final IconData icon;
  final bool amber;
  final VoidCallback onTap;

  @override
  State<_PulseTile> createState() => _PulseTileState();
}

class _PulseTileState extends State<_PulseTile> {
  bool pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final color = widget.amber ? AppTokens.warning : theme.colorScheme.primary;

    return AnimatedScale(
      scale: pressed && !reduceMotion ? 0.97 : 1,
      duration: AppTokens.press,
      child: SizedBox(
        width: widget.width,
        child: Material(
          color: dark
              ? AppTokens.darkElevated.withValues(alpha: 0.7)
              : AppTokens.lightBackground,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              widget.onTap();
            },
            onHighlightChanged: (v) => setState(() => pressed = v),
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(widget.icon, size: 18, color: color),
                  const SizedBox(height: 10),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      widget.value,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(widget.label, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TodayTimeline extends StatelessWidget {
  const _TodayTimeline({required this.today, required this.state});
  final List<Job> today;
  final DemoState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Panel(
      padding: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  "Today's appointment timeline",
                  style: theme.textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: () => context.go('/bookings?filter=today'),
                child: const Text('All →'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (today.isEmpty)
            const EmptyState(
              'Clear schedule today',
              'No active appointments for today. Book a new service to get started.',
            )
          else
            for (var i = 0; i < today.length; i++)
              _TimelineRow(
                job: today[i],
                state: state,
                isLast: i == today.length - 1,
              ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.job,
    required this.state,
    required this.isLast,
  });

  final Job job;
  final DemoState state;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final customer = state.customer(job.customerId);
    final service = state.service(job.serviceId);

    return InkWell(
      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      onTap: () => showJobDetail(context, job.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 64,
              child: Text(
                timeLabel(job.scheduledAt),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Column(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(top: 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!isLast)
                  Container(width: 1.5, height: 36, color: theme.dividerColor),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${customer.name} · ${service.name}',
                    style: theme.textTheme.titleSmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${state.technicianName(job.technicianId)} · ${money(job.amount)}',
                    style: theme.textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            StatusPill(job.status),
          ],
        ),
      ),
    );
  }
}

class RevenueChart extends StatefulWidget {
  const RevenueChart({required this.jobs, super.key});
  final List<Job> jobs;
  @override
  State<RevenueChart> createState() => _RevenueChartState();
}

class _RevenueChartState extends State<RevenueChart> {
  int rangeDays = 7;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = List.generate(
      rangeDays,
      (i) => today.subtract(Duration(days: rangeDays - 1 - i)),
    );
    final values = days
        .map(
          (day) =>
              widget.jobs
                  .where((j) => j.paidAt != null && sameDay(j.paidAt!, day))
                  .fold(0, (sum, j) => sum + j.collected) /
              100,
        )
        .toList();
    final total = (values.fold(0.0, (a, b) => a + b) * 100).round();
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      label:
          'Daily collections for the last $rangeDays days. Total ${money(total)}.',
      child: Panel(
        padding: 20,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Text('Collection trend', style: theme.textTheme.titleLarge),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final d in const [7, 14, 30])
                      ChoiceChip(
                        label: Text('${d}D'),
                        selected: rangeDays == d,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => rangeDays = d);
                        },
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(money(total), style: theme.textTheme.headlineMedium),
            const SizedBox(height: 2),
            Text(
              'Last $rangeDays days · recorded demo payments',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 184,
              child: LineChart(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 240),
                LineChartData(
                  minY: 0,
                  minX: 0,
                  maxX: (rangeDays - 1).toDouble(),
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) =>
                        FlLine(color: theme.dividerColor, strokeWidth: 1),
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
                        reservedSize: 28,
                        interval: rangeDays == 7
                            ? 1
                            : (rangeDays / 6).ceilToDouble(),
                        getTitlesWidget: (v, meta) {
                          final idx = v.toInt().clamp(0, rangeDays - 1);
                          final d = days[idx];
                          final label = rangeDays == 7
                              ? const [
                                  'Mon',
                                  'Tue',
                                  'Wed',
                                  'Thu',
                                  'Fri',
                                  'Sat',
                                  'Sun',
                                ][d.weekday - 1]
                              : '${d.day}/${d.month}';
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              label,
                              style: const TextStyle(fontSize: 10),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: List.generate(
                        rangeDays,
                        (i) => FlSpot(i.toDouble(), values[i]),
                      ),
                      color: primary,
                      barWidth: 3,
                      isCurved: true,
                      preventCurveOverShooting: true,
                      dotData: FlDotData(show: rangeDays == 7),
                      belowBarData: BarAreaData(
                        show: true,
                        color: primary.withValues(alpha: 0.09),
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
