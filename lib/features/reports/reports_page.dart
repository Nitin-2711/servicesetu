import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/design_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/editor_dialog.dart';
import '../../shared/data/demo_store.dart';
import '../../shared/domain/models.dart';
import '../dashboard/dashboard_page.dart';

class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});
  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  String section = 'summary';

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(demoProvider);
    final business = state.business;
    final store = ref.read(demoProvider.notifier);
    final jobs = state.tenantJobs;
    final invoiced = jobs
        .where((j) => j.invoiceNumber != null)
        .fold(0, (v, j) => v + j.amount);
    final collected = jobs.fold(0, (v, j) => v + j.collected);
    final expensesTotal = state.tenantExpenses.fold(
      0,
      (v, e) => v + e.amountPaise,
    );
    final netProfit = collected - expensesTotal;
    final completed = jobs
        .where(
          (j) => j.status == JobStatus.completed || j.status == JobStatus.paid,
        )
        .length;
    final lowStockCount = state.tenantInventory.where((i) => i.isLow).length;
    final activeAmcCount = state.tenantAmc.where((a) => a.active).length;

    final tabs = <String, String>{
      'summary': 'Summary',
      if (business.hasFeature(FeatureFlag.inventory))
        'inventory': 'Inventory ($lowStockCount low)',
      if (business.hasFeature(FeatureFlag.expenses)) 'expenses': 'Expenses',
      if (business.hasFeature(FeatureFlag.amc)) 'amc': 'AMC ($activeAmcCount)',
      'payments': 'Payments',
    };
    final activeSection = tabs.containsKey(section) ? section : 'summary';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeading(
          'Business reports',
          'Invoicing, payments, inventory, expenses, and AMC · Demo records.',
          action: business.hasFeature(FeatureFlag.exports)
              ? OutlinedButton.icon(
                  onPressed: () {
                    final csv = StringBuffer(
                      'job_id,invoice,status,amount_paise,collected_paise\n',
                    );
                    for (final j in jobs) {
                      csv.writeln(
                        '${j.id},${j.invoiceNumber ?? ''},${j.status.name},${j.amount},${j.collected}',
                      );
                    }
                    Clipboard.setData(ClipboardData(text: csv.toString()));
                    inform(context, 'CSV report copied to clipboard.');
                  },
                  icon: const Icon(Icons.copy_outlined, size: 18),
                  label: const Text('Copy CSV'),
                )
              : null,
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final entry in tabs.entries)
              ChoiceChip(
                label: Text(entry.value),
                selected: activeSection == entry.key,
                onSelected: (_) => setState(() => section = entry.key),
              ),
          ],
        ),
        const SizedBox(height: 20),
        if (activeSection == 'summary') ...[
          LayoutBuilder(
            builder: (context, c) {
              final w = c.maxWidth < 340
                  ? c.maxWidth
                  : c.maxWidth < 800
                  ? (c.maxWidth - 12) / 2
                  : (c.maxWidth - 36) / 4;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: w,
                    child: AnimatedStatCard(
                      label: 'Invoiced',
                      value: money(invoiced),
                      icon: Icons.receipt_long_outlined,
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: AnimatedStatCard(
                      label: 'Collected',
                      value: money(collected),
                      icon: Icons.payments_outlined,
                      accentColor: context.ssColors.success,
                      onTap: () => context.go('/bookings?filter=paid'),
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: AnimatedStatCard(
                      label: 'Expenses',
                      value: money(expensesTotal),
                      icon: Icons.trending_down_outlined,
                      accentColor: context.ssColors.warning,
                      onTap: business.hasFeature(FeatureFlag.expenses)
                          ? () => setState(() => section = 'expenses')
                          : null,
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: AnimatedStatCard(
                      label: 'Net profit',
                      value: money(netProfit),
                      icon: Icons.account_balance_wallet_outlined,
                      subtitle: '$completed completed',
                      accentColor: netProfit >= 0
                          ? context.ssColors.success
                          : Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          Panel(
            padding: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Collection progress',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Text(
                      'Outstanding ${money(invoiced - collected)}',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(fontFeatures: AppTokens.tabularFeatures),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: invoiced == 0
                        ? 0
                        : (collected / invoiced).clamp(0.0, 1.0),
                    minHeight: 8,
                    color: context.ssColors.success,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          RevenueChart(jobs: jobs),
        ] else if (activeSection == 'inventory') ...[
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: () => editRecord(
                context,
                title: 'Add inventory part',
                fields: const [
                  EditorField('Part name'),
                  EditorField('SKU'),
                  EditorField('Opening quantity', numeric: true),
                  EditorField('Minimum alert level', numeric: true),
                  EditorField('Unit price (₹)', numeric: true),
                ],
                onSave: (v) {
                  final qty = int.tryParse(v[2]);
                  final minQty = int.tryParse(v[3]);
                  final unitPrice = parseMoney(v[4]);
                  if (qty == null || minQty == null || unitPrice == null) {
                    throw StateError('Enter valid numeric quantities & price.');
                  }
                  store.addInventoryItem(v[0], v[1], qty, minQty, unitPrice);
                },
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add part'),
            ),
          ),
          const SizedBox(height: 12),
          for (final item in state.tenantInventory)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Panel(
                padding: 16,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '${item.sku} · ${money(item.unitPricePaise)} · Min ${item.minQuantity}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${item.quantity}',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: item.isLow
                            ? Theme.of(context).colorScheme.error
                            : null,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Decrease ${item.name}',
                      onPressed: item.quantity > 0
                          ? () => store.adjustInventoryStock(item.id, -1)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    IconButton(
                      tooltip: 'Increase ${item.name}',
                      onPressed: () => store.adjustInventoryStock(item.id, 1),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
              ),
            ),
        ] else if (activeSection == 'expenses') ...[
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: () => editRecord(
                context,
                title: 'Record expense',
                fields: const [
                  EditorField('Title'),
                  EditorField('Category', initial: 'Parts'),
                  EditorField('Amount (₹)', numeric: true),
                ],
                onSave: (v) {
                  final amount = parseMoney(v[2]);
                  if (amount == null || amount <= 0) {
                    throw StateError('Enter a positive expense amount.');
                  }
                  store.addExpense(
                    v[0],
                    v[1],
                    amount,
                    'exp-${DateTime.now().microsecondsSinceEpoch}',
                  );
                },
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add expense'),
            ),
          ),
          const SizedBox(height: 12),
          for (final exp in state.tenantExpenses)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Panel(
                padding: 16,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            exp.title,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '${exp.category} · ${dayLabel(exp.recordedAt)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      money(exp.amountPaise),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
            ),
        ] else if (activeSection == 'amc') ...[
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: () {
                if (state.tenantCustomers.isEmpty ||
                    state.activeTenantServices.isEmpty) {
                  inform(context, 'Add a customer and active service first.');
                  return;
                }
                editRecord(
                  context,
                  title: 'Add AMC contract',
                  fields: const [
                    EditorField('Annual price (₹)', numeric: true),
                  ],
                  onSave: (v) {
                    final amount = parseMoney(v[0]);
                    if (amount == null || amount <= 0) {
                      throw StateError('Enter a positive annual price.');
                    }
                    store.addAmcContract(
                      state.tenantCustomers.first.id,
                      state.activeTenantServices.first.id,
                      amount,
                      DateTime.now().add(const Duration(days: 30)),
                    );
                  },
                );
              },
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add AMC'),
            ),
          ),
          const SizedBox(height: 12),
          for (final amc in state.tenantAmc)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Panel(
                padding: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            state.customer(amc.customerId).name,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        Text(
                          money(amc.annualPricePaise),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${state.service(amc.serviceId).name} · Due ${dayLabel(amc.nextDueAt)} · ${amc.active ? 'Active' : 'Paused'}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton(
                          onPressed: () => store.renewAmcContract(amc.id),
                          child: const Text('Renew +1 year'),
                        ),
                        TextButton(
                          onPressed: () => store.toggleAmcContract(amc.id),
                          child: Text(amc.active ? 'Pause' : 'Resume'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ] else ...[
          if (state.tenantPayments.isEmpty)
            const Panel(
              child: EmptyState(
                'No itemized payments recorded yet',
                'Record a partial or full payment on any completed job to see it here.',
              ),
            )
          else
            for (final p in state.tenantPayments.reversed)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Panel(
                  padding: 16,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.jobId,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              '${p.method.toUpperCase()} · ${dayLabel(p.recordedAt)} ${timeLabel(p.recordedAt)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        money(p.amountPaise),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ],
    );
  }
}
