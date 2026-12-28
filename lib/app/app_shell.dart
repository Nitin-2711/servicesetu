import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/routing/destinations.dart';
import '../core/theme/design_tokens.dart';
import '../core/widgets/command_palette.dart';
import '../core/widgets/components.dart';
import '../shared/data/demo_store.dart';
import '../shared/domain/models.dart';
import '../l10n/strings.dart';
import '../features/jobs/job_detail.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.child, required this.path, super.key});
  final Widget child;
  final String path;
  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool collapsed = false;
  final bucket = PageStorageBucket();
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(demoProvider);
    final entries = destinations(state.role);
    final index = entries.indexWhere((d) => d.path == widget.path);
    final current = index < 0 ? 0 : index;
    final width = MediaQuery.sizeOf(context).width;
    final mobile = width < 700;
    final rail = width < 1100 || collapsed;
    final navEntries = entries.length > 4
        ? [
            ...entries.take(3),
            const Destination('/more', 'More', Icons.more_horiz),
          ]
        : entries;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () =>
            showCommandPalette(context, state),
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
            showCommandPalette(context, state),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: SafeArea(
            child: Row(
              children: [
                if (!mobile) _sidebar(context, entries, current, rail),
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        height: 76,
                        padding: EdgeInsets.symmetric(
                          horizontal: mobile ? 16 : 28,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          border: Border(
                            bottom: BorderSide(
                              color: Theme.of(context).dividerColor,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Flexible(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 260,
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    isExpanded: true,
                                    value: state.businessId,
                                    icon: const Icon(
                                      Icons.keyboard_arrow_down,
                                      size: 20,
                                    ),
                                    items: state.businesses
                                        .map(
                                          (b) => DropdownMenuItem(
                                            value: b.id,
                                            child: Row(
                                              children: [
                                                Container(
                                                  width: 32,
                                                  height: 32,
                                                  decoration: BoxDecoration(
                                                    color: b.color.withValues(
                                                      alpha: .10,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          9,
                                                        ),
                                                  ),
                                                  child: Icon(
                                                    b.id == 'ro'
                                                        ? Icons
                                                              .water_drop_outlined
                                                        : Icons.ac_unit,
                                                    size: 18,
                                                    color: b.color,
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Text(
                                                    b.name,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .titleMedium,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (v) {
                                      if (v != null) {
                                        ref
                                            .read(demoProvider.notifier)
                                            .switchBusiness(v);
                                      }
                                    },
                                  ),
                                ),
                              ),
                            ),
                            const Spacer(),
                            if (width > 1100) ...[
                              SizedBox(
                                width: 260,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                    side: BorderSide(
                                      color: Theme.of(context).dividerColor,
                                    ),
                                  ),
                                  onPressed: () =>
                                      showCommandPalette(context, state),
                                  icon: const Icon(Icons.search, size: 18),
                                  label: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          tr(
                                            context,
                                            'Search bookings, customers…',
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 11),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color:
                                              context.ssColors.lavenderSurface,
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        child: const Text(
                                          '⌘K',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ] else
                              IconButton(
                                tooltip: 'Search bookings',
                                onPressed: () =>
                                    showCommandPalette(context, state),
                                icon: const Icon(Icons.search),
                              ),
                            const SizedBox(width: 8),
                            IconButton(
                              tooltip: tr(context, 'Notifications'),
                              onPressed: () => _notifications(context, state),
                              icon: Badge(
                                isLabelVisible:
                                    state.unreadNotificationsCount > 0,
                                smallSize: 8,
                                child: const Icon(
                                  Icons.notifications_none_outlined,
                                ),
                              ),
                            ),
                            if (!mobile) ...[
                              const SizedBox(width: 16),
                              const InitialAvatar('Nitin Kumar'),
                            ],
                          ],
                        ),
                      ),
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: mobile ? 16 : 28,
                          vertical: 10,
                        ),
                        color: Theme.of(context).colorScheme.primary
                            .withValues(alpha: .055),
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 16,
                          runSpacing: 4,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.science_outlined,
                                  size: 16,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(width: 6),
                                const Text(
                                  'DEMO WORKSPACE',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: .8,
                                  ),
                                ),
                              ],
                            ),
                            DropdownButtonHideUnderline(
                              child: DropdownButton<DemoRole>(
                                value: state.role,
                                isDense: false,
                                items: DemoRole.values
                                    .map(
                                      (r) => DropdownMenuItem(
                                        value: r,
                                        child: Text(
                                          r.label,
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (r) {
                                  if (r != null) {
                                    ref
                                        .read(demoProvider.notifier)
                                        .switchRole(r);
                                    context.go(destinations(r).first.path);
                                  }
                                },
                              ),
                            ),
                            if (state.role == DemoRole.customer ||
                                state.role == DemoRole.technician)
                              DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: state.role == DemoRole.customer
                                      ? state.customerIdentity
                                      : state.technicianIdentity,
                                  isDense: false,
                                  items: state.role == DemoRole.customer
                                      ? state.tenantCustomers
                                            .map(
                                              (c) => DropdownMenuItem(
                                                value: c.id,
                                                child: Text(
                                                  c.name,
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ),
                                            )
                                            .toList()
                                      : state.tenantTechnicians
                                            .map(
                                              (t) => DropdownMenuItem(
                                                value: t.id,
                                                child: Text(
                                                  t.name,
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ),
                                            )
                                            .toList(),
                                  onChanged: (id) {
                                    if (id != null) {
                                      ref
                                          .read(demoProvider.notifier)
                                          .switchIdentity(id);
                                    }
                                  },
                                ),
                              ),
                            if (width >= 900)
                              const Text(
                                'Fictional data · Changes reset on reload',
                                style: TextStyle(fontSize: 11),
                              ),
                          ],
                        ),
                      ),
                      if (!state.business.active)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          color: Theme.of(context).colorScheme.errorContainer,
                          child: const Text(
                            'Business suspended · demo changes are disabled. Reactivate in the platform admin view.',
                          ),
                        ),
                      Expanded(
                        child: PageStorage(bucket: bucket, child: widget.child),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: mobile
              ? SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                    child: GlassSurface(
                      borderRadius: AppTokens.radiusXl,
                      blur: 14,
                      child: NavigationBar(
                        backgroundColor: Colors.transparent,
                        selectedIndex: current > 2 && entries.length > 4
                            ? 3
                            : current,
                        onDestinationSelected: (i) {
                          HapticFeedback.selectionClick();
                          if (navEntries[i].path == '/more') {
                            showModalBottomSheet<void>(
                              context: context,
                              showDragHandle: true,
                              builder: (context) => SafeArea(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: entries
                                      .skip(3)
                                      .map(
                                        (d) => ListTile(
                                          leading: Icon(d.icon),
                                          title: Text(tr(context, d.label)),
                                          onTap: () {
                                            Navigator.pop(context);
                                            this.context.go(d.path);
                                          },
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                            );
                          } else {
                            context.go(navEntries[i].path);
                          }
                        },
                        destinations: navEntries
                            .map(
                              (d) => NavigationDestination(
                                icon: Icon(d.icon),
                                label: tr(context, d.label),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ),
                )
              : null,
        ),
      ),
    );
  }

  Widget _sidebar(
    BuildContext context,
    List<Destination> entries,
    int current,
    bool rail,
  ) => AnimatedContainer(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200),
    width: rail ? 84 : 236,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      border: Border(right: BorderSide(color: Theme.of(context).dividerColor)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 92,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: rail ? 20 : 24),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.hub_outlined,
                    color: Colors.white,
                    size: 23,
                  ),
                ),
                if (!rail) ...[
                  const SizedBox(width: 10),
                  const Text(
                    'ServiceSetu',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 19,
                      letterSpacing: -.6,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (!rail)
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 16, 24, 20),
            child: Text(
              'WORKSPACE',
              style: TextStyle(
                fontSize: 10,
                color: Color(0xff64748b),
                letterSpacing: 1.6,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              for (var i = 0; i < entries.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Tooltip(
                    message: rail ? tr(context, entries[i].label) : '',
                    child: Material(
                      color: current == i
                          ? Theme.of(context).colorScheme.primary
                                .withValues(alpha: .09)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => context.go(entries[i].path),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: rail ? 16 : 12,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              if (!rail)
                                AnimatedContainer(
                                  duration:
                                      MediaQuery.disableAnimationsOf(context)
                                      ? Duration.zero
                                      : const Duration(milliseconds: 180),
                                  width: 3,
                                  height: current == i ? 18 : 0,
                                  margin: const EdgeInsets.only(right: 10),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                ),
                              Icon(
                                entries[i].icon,
                                size: 20,
                                color: current == i
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                              ),
                              if (!rail) ...[
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    tr(context, entries[i].label),
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: current == i
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                      color: current == i
                                          ? Theme.of(context)
                                                .colorScheme
                                                .primary
                                          : Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (!rail)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Built for better service.',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Less busywork.\nMore happy customers.',
                    style: TextStyle(fontSize: 11, height: 1.6),
                  ),
                ],
              ),
            ),
          ),
        if (MediaQuery.sizeOf(context).width >= 1100)
          Padding(
            padding: const EdgeInsets.all(16),
            child: IconButton(
              tooltip: collapsed ? 'Expand sidebar' : 'Collapse sidebar',
              onPressed: () => setState(() => collapsed = !collapsed),
              icon: Icon(
                collapsed
                    ? Icons.keyboard_double_arrow_right
                    : Icons.keyboard_double_arrow_left,
              ),
            ),
          ),
      ],
    ),
  );
  Future<void> _notifications(BuildContext context, DemoState state) =>
      showDialog<void>(
        context: context,
        builder: (context) {
          final notifications = state.tenantNotifications;
          final jobs = [...state.visibleJobs]
            ..sort((a, b) => b.events.last.at.compareTo(a.events.last.at));
          return AlertDialog(
            title: const Text('Workspace activity'),
            content: SizedBox(
              width: 460,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final n in notifications.take(5))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          n.read
                              ? Icons.notifications_none
                              : Icons.notifications_active_outlined,
                          color: n.read
                              ? null
                              : Theme.of(context).colorScheme.primary,
                        ),
                        title: Text(n.title),
                        subtitle: Text(n.body),
                      ),
                    if (notifications.isEmpty && jobs.isEmpty)
                      const Text('No recent activity.'),
                    for (final job in jobs.take(4))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.history),
                        title: Text(job.events.last.message),
                        subtitle: Text(
                          '${job.id} · ${state.customer(job.customerId).name}',
                        ),
                        onTap: state.role == DemoRole.admin
                            ? null
                            : () {
                                Navigator.pop(context);
                                showJobDetail(this.context, job.id);
                              },
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              if (state.unreadNotificationsCount > 0)
                TextButton(
                  onPressed: () {
                    ref.read(demoProvider.notifier).markAllNotificationsRead();
                    Navigator.pop(context);
                  },
                  child: const Text('Mark all read'),
                ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          );
        },
      );
}
