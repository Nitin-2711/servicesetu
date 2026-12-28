import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/bookings/booking_form.dart';
import '../../features/jobs/job_detail.dart';
import '../../shared/data/demo_store.dart';
import '../../shared/domain/models.dart';
import '../routing/destinations.dart';
import '../theme/design_tokens.dart';
import 'components.dart';

Future<void> showCommandPalette(BuildContext context, DemoState state) =>
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.36),
      builder: (_) => _CommandPaletteDialog(state: state),
    );

class _CommandPaletteDialog extends StatefulWidget {
  const _CommandPaletteDialog({required this.state});
  final DemoState state;

  @override
  State<_CommandPaletteDialog> createState() => _CommandPaletteDialogState();
}

class _CommandPaletteDialogState extends State<_CommandPaletteDialog> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final term = query.trim().toLowerCase();
    final routes = destinations(state.role)
        .where((d) => d.label.toLowerCase().contains(term))
        .toList();
    final jobs = state.visibleJobs
        .where(
          (j) =>
              '${j.id} ${state.customer(j.customerId).name} ${state.service(j.serviceId).name}'
                  .toLowerCase()
                  .contains(term),
        )
        .take(6)
        .toList();
    final canBook =
        state.role == DemoRole.owner || state.role == DemoRole.customer;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540, maxHeight: 520),
        child: GlassSurface(
          borderRadius: AppTokens.radiusXl,
          blur: 16,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
                child: TextField(
                  autofocus: true,
                  onChanged: (v) => setState(() => query = v),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search, size: 20),
                    hintText: 'Jump to page, booking, customer or action…',
                    suffixIcon: IconButton(
                      tooltip: 'Close search',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, size: 18),
                    ),
                  ),
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(8),
                  children: [
                    if (canBook &&
                        (term.isEmpty ||
                            'new booking create'.contains(term))) ...[
                      _sectionLabel(context, 'QUICK ACTION'),
                      ListTile(
                        dense: true,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppTokens.radiusSm,
                          ),
                        ),
                        leading: Icon(
                          Icons.add_circle_outline,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        title: const Text('Create new booking'),
                        trailing: const Icon(Icons.arrow_forward, size: 16),
                        onTap: () {
                          Navigator.pop(context);
                          showBookingForm(context);
                        },
                      ),
                    ],
                    if (routes.isNotEmpty) ...[
                      _sectionLabel(context, 'PAGES'),
                      for (final d in routes)
                        ListTile(
                          dense: true,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppTokens.radiusSm,
                            ),
                          ),
                          leading: Icon(d.icon, size: 18),
                          title: Text(d.label),
                          trailing: Text(
                            d.path,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          onTap: () {
                            Navigator.pop(context);
                            context.go(d.path);
                          },
                        ),
                    ],
                    if (jobs.isNotEmpty) ...[
                      _sectionLabel(context, 'BOOKINGS'),
                      for (final j in jobs)
                        ListTile(
                          dense: true,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppTokens.radiusSm,
                            ),
                          ),
                          leading: InitialAvatar(
                            state.customer(j.customerId).name,
                            size: 28,
                          ),
                          title: Text(
                            '${state.customer(j.customerId).name} · ${j.id}',
                          ),
                          subtitle: Text(state.service(j.serviceId).name),
                          trailing: StatusPill(j.status),
                          onTap: () {
                            Navigator.pop(context);
                            showJobDetail(context, j.id);
                          },
                        ),
                    ],
                    if (routes.isEmpty && jobs.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: Text('No matching results.')),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}
