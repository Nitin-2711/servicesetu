import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/data/demo_store.dart';
import '../../shared/domain/models.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/editor_dialog.dart';
import '../bookings/bookings_page.dart';

class TeamPage extends ConsumerWidget {
  const TeamPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(demoProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeading(
          'Your service team',
          '${state.tenantTechnicians.length} specialists keeping your business moving.',
          action: FilledButton.icon(
            onPressed: () => editRecord(
              context,
              title: 'Add demo technician',
              fields: const [EditorField('Name'), EditorField('Specialty')],
              onSave: (v) =>
                  ref.read(demoProvider.notifier).addTechnician(v[0], v[1]),
            ),
            icon: const Icon(Icons.person_add_alt, size: 18),
            label: const Text('Add technician'),
          ),
        ),
        for (final t in state.tenantTechnicians)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      InitialAvatar(t.name, size: 48),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.name,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            Text(t.specialty),
                          ],
                        ),
                      ),
                      Text(
                        t.active
                            ? '${state.tenantJobs.where((j) => j.technicianId == t.id && !j.status.terminal && j.status != JobStatus.completed).length} active'
                            : 'Inactive',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: t.active
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value:
                          (state.tenantJobs
                                      .where(
                                        (j) =>
                                            j.technicianId == t.id &&
                                            !j.status.terminal &&
                                            j.status != JobStatus.completed,
                                      )
                                      .length /
                                  4)
                              .clamp(0.0, 1.0),
                      minHeight: 6,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (context) => Dialog(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxWidth: 650,
                                maxHeight: 700,
                              ),
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${t.name} · Jobs',
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleLarge,
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Close assignments',
                                          onPressed: () =>
                                              Navigator.pop(context),
                                          icon: const Icon(Icons.close),
                                        ),
                                      ],
                                    ),
                                    JobList(
                                      jobs: state.tenantJobs
                                          .where((j) => j.technicianId == t.id)
                                          .toList(),
                                      state: state,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        child: const Text('View assignments'),
                      ),
                      TextButton.icon(
                        onPressed: () => editRecord(
                          context,
                          title: 'Edit technician',
                          fields: [
                            EditorField('Name', initial: t.name),
                            EditorField('Specialty', initial: t.specialty),
                          ],
                          onSave: (v) => ref
                              .read(demoProvider.notifier)
                              .updateTechnician(t.id, v[0], v[1]),
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit'),
                      ),
                      TextButton.icon(
                        onPressed: () => ref
                            .read(demoProvider.notifier)
                            .toggleTechnicianActive(t.id),
                        icon: Icon(
                          t.active
                              ? Icons.pause_circle_outline
                              : Icons.play_circle_outline,
                          size: 18,
                        ),
                        label: Text(t.active ? 'Set inactive' : 'Set active'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
