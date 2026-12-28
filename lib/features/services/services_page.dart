import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/data/demo_store.dart';
import '../../shared/domain/models.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/editor_dialog.dart';
import '../bookings/booking_form.dart';

class ServicesPage extends ConsumerWidget {
  const ServicesPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(demoProvider);
    final isOwner = state.role == DemoRole.owner;
    final services = isOwner
        ? state.tenantServices
        : state.activeTenantServices;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeading(
          'Service catalogue',
          'Expert care. Clear pricing. One easy booking.',
          action: state.role == DemoRole.owner
              ? FilledButton.icon(
                  onPressed: () => editRecord(
                    context,
                    title: 'Add a service',
                    fields: const [
                      EditorField('Service name'),
                      EditorField('Description'),
                      EditorField('Price in rupees', numeric: true),
                      EditorField('Duration in minutes', numeric: true),
                    ],
                    onSave: (v) {
                      final price = parseMoney(v[2]);
                      final minutes = int.tryParse(v[3]);
                      if (price == null || minutes == null) {
                        throw StateError('Enter a valid price and duration.');
                      }
                      ref
                          .read(demoProvider.notifier)
                          .addService(v[0], v[1], price, minutes);
                    },
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add service'),
                )
              : null,
        ),
        LayoutBuilder(
          builder: (context, c) {
            final columns = c.maxWidth > 1000
                ? 3
                : c.maxWidth > 650
                ? 2
                : 1;
            return Wrap(
              spacing: 20,
              runSpacing: 20,
              children: services
                  .map(
                    (service) => SizedBox(
                      width: (c.maxWidth - (columns - 1) * 20) / columns,
                      child: Opacity(
                        opacity: service.active ? 1 : .6,
                        child: Panel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary
                                          .withValues(alpha: .08),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      state.businessId == 'ro'
                                          ? Icons.water_drop_outlined
                                          : Icons.ac_unit,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary,
                                    ),
                                  ),
                                  const Spacer(),
                                  if (!service.active)
                                    const Text(
                                      'Paused',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  if (isOwner) ...[
                                    IconButton(
                                      tooltip: 'Edit ${service.name}',
                                      onPressed: () => editRecord(
                                        context,
                                        title: 'Edit service',
                                        fields: [
                                          EditorField(
                                            'Service name',
                                            initial: service.name,
                                          ),
                                          EditorField(
                                            'Description',
                                            initial: service.description,
                                          ),
                                          EditorField(
                                            'Price in rupees',
                                            initial: (service.price / 100)
                                                .toStringAsFixed(2),
                                            numeric: true,
                                          ),
                                          EditorField(
                                            'Duration in minutes',
                                            initial: service.minutes.toString(),
                                            numeric: true,
                                          ),
                                        ],
                                        onSave: (v) {
                                          final price = parseMoney(v[2]);
                                          final minutes = int.tryParse(v[3]);
                                          if (price == null ||
                                              minutes == null) {
                                            throw StateError(
                                              'Enter a valid price and duration.',
                                            );
                                          }
                                          ref
                                              .read(demoProvider.notifier)
                                              .updateService(
                                                service.id,
                                                v[0],
                                                v[1],
                                                price,
                                                minutes,
                                              );
                                        },
                                      ),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 18,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: service.active
                                          ? 'Pause ${service.name}'
                                          : 'Activate ${service.name}',
                                      onPressed: () => ref
                                          .read(demoProvider.notifier)
                                          .toggleServiceActive(service.id),
                                      icon: Icon(
                                        service.active
                                            ? Icons.pause_circle_outline
                                            : Icons.play_circle_outline,
                                        size: 18,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 24),
                              Text(
                                service.name,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 12),
                              Text(service.description),
                              const SizedBox(height: 24),
                              Wrap(
                                spacing: 12,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    money(service.price),
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineMedium,
                                  ),
                                  Text('· ${service.minutes} min'),
                                ],
                              ),
                              const SizedBox(height: 20),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton(
                                  onPressed: service.active
                                      ? () => showBookingForm(
                                          context,
                                          serviceId: service.id,
                                        )
                                      : null,
                                  child: Text(
                                    service.active ? 'Book service' : 'Paused',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}
