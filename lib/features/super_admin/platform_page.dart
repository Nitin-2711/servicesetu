import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/design_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/components.dart';
import '../../shared/data/demo_store.dart';
import '../../shared/domain/models.dart';

class PlatformPage extends ConsumerWidget {
  const PlatformPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(demoProvider);
    final store = ref.read(demoProvider.notifier);
    final mrrPaise = state.businesses
        .where((b) => b.active)
        .fold(0, (sum, b) => sum + b.plan.monthlyPricePaise);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeading(
          'Platform overview',
          '${state.businesses.length} demo businesses · ${state.businesses.where((b) => b.active).length} active',
        ),
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                context.ssColors.heroStart,
                context.ssColors.heroMid,
                context.ssColors.heroEnd,
              ],
            ),
            borderRadius: BorderRadius.circular(AppTokens.radiusXl),
            boxShadow: AppTokens.shadowMd(
              dark: Theme.of(context).brightness == Brightness.dark,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Monthly Recurring Revenue',
                style: TextStyle(color: Color(0xe0ffffff), fontSize: 13),
              ),
              const SizedBox(height: 8),
              Text(
                'MRR ${money(mrrPaise)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1.1,
                  fontFeatures: AppTokens.tabularFeatures,
                ),
              ),
            ],
          ),
        ),
        for (final b in state.businesses)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      InitialAvatar(b.name, size: 48),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b.name,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            Text('${b.kind} · ${b.slug} · ${b.plan.label}'),
                          ],
                        ),
                      ),
                      Icon(
                        b.active
                            ? Icons.check_circle_outline
                            : Icons.pause_circle_outline,
                        color: b.active
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.error,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '${state.customers.where((c) => c.businessId == b.id).length} customers · ${state.jobs.where((j) => j.businessId == b.id).length} bookings · ${b.active ? 'Active' : 'Suspended'} · ${money(b.plan.monthlyPricePaise)}/mo',
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<SubscriptionPlan>(
                    isExpanded: true,
                    initialValue: b.plan,
                    decoration: const InputDecoration(
                      labelText: 'Subscription plan',
                    ),
                    items: SubscriptionPlan.values
                        .map(
                          (p) => DropdownMenuItem(
                            value: p,
                            child: Text(
                              '${p.label} · ${money(p.monthlyPricePaise)}/mo (up to ${p.maxTechs} techs)',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (p) {
                      if (p != null) store.setBusinessPlan(b.id, p);
                    },
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final flag in FeatureFlag.values)
                        FilterChip(
                          label: Text(flag.label),
                          selected: b.hasFeature(flag),
                          onSelected: (_) =>
                              store.toggleFeatureFlag(b.id, flag),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () async {
                      if (await confirmAction(
                            context,
                            '${b.active ? 'Suspend' : 'Reactivate'} ${b.name}?',
                            'This changes only this local demonstration.',
                          ) &&
                          context.mounted) {
                        store.toggleBusiness(b.id);
                      }
                    },
                    child: Text(
                      b.active ? 'Suspend business' : 'Reactivate business',
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (state.auditLog.isNotEmpty) ...[
          const SizedBox(height: 8),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Platform audit log',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                for (final entry in state.auditLog.take(10))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      '${dayLabel(entry.at)} ${timeLabel(entry.at)} · ${entry.businessId.toUpperCase()} · ${entry.message}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
