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

    final hero = _IndigoFinancialHero(
      jobs: jobs,
      collected: collected,
      outstanding: outstanding,
      todayCount: today.length,
      onNewBooking: () => showBookingForm(context),
      onViewToday: () => context.go('/bookings?filter=today'),
      onViewReports: () => context.go('/reports'),
    );

    final pulse = _OperationalPulse(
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
          '${state.business.name} · ${dayLabel(now)} · INR',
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
                      Expanded(flex: 7, child: hero),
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

class _IndigoFinancialHero extends StatefulWidget {
  const _IndigoFinancialHero({
    required this.jobs,
    required this.collected,
    required this.outstanding,
    required this.todayCount,
    required this.onNewBooking,
    required this.onViewToday,
    required this.onViewReports,
  });

  final List<Job> jobs;
  final int collected;
  final int outstanding;
  final int todayCount;
  final VoidCallback onNewBooking;
  final VoidCallback onViewToday;
  final VoidCallback onViewReports;

  @override
  State<_IndigoFinancialHero> createState() => _IndigoFinancialHeroState();
}

class _IndigoFinancialHeroState extends State<_IndigoFinancialHero> {
  int rangeDays = 7;
  late List<DateTime> _days;
  late List<double> _values;
  late int _rangeTotal;

  @override
  void initState() {
    super.initState();
    _recompute();
  }

  @override
  void didUpdateWidget(covariant _IndigoFinancialHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.jobs, widget.jobs)) {
      _recompute();
    }
  }

  void _recompute() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _days = List.generate(
      rangeDays,
      (i) => today.subtract(Duration(days: rangeDays - 1 - i)),
    );
    _values = _days
        .map(
          (day) =>
              widget.jobs
                  .where((j) => j.paidAt != null && sameDay(j.paidAt!, day))
                  .fold(0, (sum, j) => sum + j.collected) /
              100,
        )
        .toList();
    _rangeTotal = (_values.fold(0.0, (a, b) => a + b) * 100).round();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.ssColors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final days = _days;
    final values = _values;
    final rangeTotal = _rangeTotal;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.heroStart, colors.heroMid, colors.heroEnd],
        ),
        borderRadius: BorderRadius.circular(AppTokens.radiusXl),
        boxShadow: AppTokens.shadowMd(dark: dark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                const Text(
                  'Revenue overview',
                  style: TextStyle(
                    color: Color(0xe0ffffff),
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
                    color: colors.peach,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${widget.todayCount} today',
                    style: const TextStyle(
                      color: Color(0xff2c1a0e),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TweenAnimationBuilder<int>(
            tween: IntTween(
              begin: reduceMotion ? widget.collected : 0,
              end: widget.collected,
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
                  letterSpacing: -1.3,
                  height: 1.1,
                  fontFeatures: AppTokens.tabularFeatures,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Collected this month · Outstanding ${money(widget.outstanding)}',
            style: const TextStyle(color: Color(0xcfffffff), fontSize: 12),
          ),
          const SizedBox(height: 18),
          // Integrated interactive revenue graph inside the hero
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Text(
                  '${rangeDays}D trend: ${money(rangeTotal)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    fontFeatures: AppTokens.tabularFeatures,
                  ),
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final d in const [7, 14, 30])
                      _RangePill(
                        label: '${d}D',
                        selected: rangeDays == d,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          if (rangeDays != d) {
                            setState(() {
                              rangeDays = d;
                              _recompute();
                            });
                          }
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 148,
            child: RepaintBoundary(
              child: LineChart(
                duration: reduceMotion ? Duration.zero : AppTokens.normal,
                LineChartData(
                  minY: 0,
                  minX: 0,
                  maxX: (rangeDays - 1).toDouble(),
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: Colors.white.withValues(alpha: 0.14),
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (_) => const Color(0xff19182b),
                      getTooltipItems: (spots) => spots
                          .map(
                            (s) => LineTooltipItem(
                              money((s.y * 100).round()),
                              const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                fontFeatures: AppTokens.tabularFeatures,
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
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
                        reservedSize: 24,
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
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              label,
                              style: const TextStyle(
                                fontSize: 10,
                                color: Color(0xcfffffff),
                              ),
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
                      color: colors.peach,
                      barWidth: 2.8,
                      isCurved: true,
                      preventCurveOverShooting: true,
                      dotData: FlDotData(show: rangeDays == 7),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            colors.peach.withValues(alpha: 0.30),
                            colors.peach.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _HeroActionButton(
                icon: Icons.calendar_today_outlined,
                label: 'Schedule',
                onTap: widget.onViewToday,
                filled: true,
              ),
              _HeroActionButton(
                icon: Icons.bar_chart_outlined,
                label: 'Reports',
                onTap: widget.onViewReports,
              ),
              _HeroActionButton(
                icon: Icons.add_circle_outline,
                label: 'Quick book',
                onTap: widget.onNewBooking,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RangePill extends StatelessWidget {
  const _RangePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(999),
    child: AnimatedContainer(
      duration: AppTokens.fast,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: selected ? Colors.white : Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: selected ? const Color(0xff4631b3) : Colors.white,
        ),
      ),
    ),
  );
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
            : Colors.white.withValues(alpha: 0.16),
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
                  color: widget.filled ? const Color(0xff4631b3) : Colors.white,
                ),
                const SizedBox(width: 6),
                Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: widget.filled
                        ? const Color(0xff4631b3)
                        : Colors.white,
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
    final colors = context.ssColors;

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
          const SizedBox(height: 10),
          Row(
            children: [
              StackedAvatarGroup(
                names: techs.map((t) => t.name).toList(),
                size: 36,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${techs.length} active specialists',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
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
                          color: colors.lavenderSurface,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          active == 0 ? 'Free' : '$active active',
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
    required this.unassigned,
    required this.outstanding,
    required this.lowStock,
    required this.activeAmc,
  });

  final int unassigned, outstanding, lowStock, activeAmc;

  @override
  Widget build(BuildContext context) {
    final colors = context.ssColors;
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth < 260 ? c.maxWidth : (c.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: w,
              child: AnimatedStatCard(
                label: 'Unassigned',
                value: '$unassigned',
                icon: Icons.assignment_ind_outlined,
                accentColor: unassigned > 0 ? colors.warning : null,
                onTap: () => context.go('/bookings?filter=unassigned'),
              ),
            ),
            SizedBox(
              width: w,
              child: AnimatedStatCard(
                label: 'Outstanding',
                value: money(outstanding),
                icon: Icons.receipt_long_outlined,
                accentColor: outstanding > 0 ? colors.warning : null,
                onTap: () => context.go('/bookings?filter=outstanding'),
              ),
            ),
            SizedBox(
              width: w,
              child: AnimatedStatCard(
                label: 'Low stock',
                value: '$lowStock',
                icon: Icons.inventory_2_outlined,
                accentColor: lowStock > 0
                    ? Theme.of(context).colorScheme.error
                    : null,
                onTap: () => context.go('/reports'),
              ),
            ),
            SizedBox(
              width: w,
              child: AnimatedStatCard(
                label: 'Active AMC',
                value: '$activeAmc',
                icon: Icons.event_repeat_outlined,
                accentColor: colors.success,
                onTap: () => context.go('/reports'),
              ),
            ),
          ],
        );
      },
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
                  "Today's service timeline",
                  style: theme.textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: () => context.go('/bookings?filter=today'),
                child: const Text('All bookings →'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (today.isEmpty)
            const EmptyState(
              'Clear schedule today',
              'No active appointments for today.',
            )
          else
            for (var i = 0; i < today.length; i++)
              InkWell(
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                onTap: () => showJobDetail(context, today[i].id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 10,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 64,
                        child: Text(
                          timeLabel(today[i].scheduledAt),
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontFeatures: AppTokens.tabularFeatures,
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
                          if (i < today.length - 1)
                            Container(
                              width: 1.5,
                              height: 36,
                              color: theme.dividerColor,
                            ),
                        ],
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${state.customer(today[i].customerId).name} · ${state.service(today[i].serviceId).name}',
                              style: theme.textTheme.titleSmall,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${state.technicianName(today[i].technicianId)} · ${money(today[i].amount)}',
                              style: theme.textTheme.bodySmall,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusPill(today[i].status),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

/// Reusable chart widget used by ReportsPage.
class RevenueChart extends StatefulWidget {
  const RevenueChart({required this.jobs, super.key});
  final List<Job> jobs;
  @override
  State<RevenueChart> createState() => _RevenueChartState();
}

class _RevenueChartState extends State<RevenueChart> {
  int rangeDays = 7;
  late List<DateTime> _days;
  late List<double> _values;
  late int _total;

  @override
  void initState() {
    super.initState();
    _recompute();
  }

  @override
  void didUpdateWidget(covariant RevenueChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.jobs, widget.jobs)) {
      _recompute();
    }
  }

  void _recompute() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _days = List.generate(
      rangeDays,
      (i) => today.subtract(Duration(days: rangeDays - 1 - i)),
    );
    _values = _days
        .map(
          (day) =>
              widget.jobs
                  .where((j) => j.paidAt != null && sameDay(j.paidAt!, day))
                  .fold(0, (sum, j) => sum + j.collected) /
              100,
        )
        .toList();
    _total = (_values.fold(0.0, (a, b) => a + b) * 100).round();
  }

  @override
  Widget build(BuildContext context) {
    final days = _days;
    final values = _values;
    final total = _total;
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Panel(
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
                        if (rangeDays != d) {
                          setState(() {
                            rangeDays = d;
                            _recompute();
                          });
                        }
                      },
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(money(total), style: theme.textTheme.headlineMedium),
          const SizedBox(height: 20),
          SizedBox(
            height: 180,
            child: RepaintBoundary(
              child: LineChart(
                duration: reduceMotion ? Duration.zero : AppTokens.normal,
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
                        color: primary.withValues(alpha: 0.11),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
