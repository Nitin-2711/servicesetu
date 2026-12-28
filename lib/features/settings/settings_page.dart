import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/data/demo_store.dart';
import '../../shared/domain/models.dart';
import '../../core/theme/design_tokens.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/editor_dialog.dart';
import 'preferences.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(demoProvider);
    final business = state.business;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeading(
          'Settings',
          'Make ServiceSetu feel like your business.',
        ),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Appearance', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Dark mode'),
                subtitle: const Text(
                  'Your preference is saved on this device.',
                ),
                value: ref.watch(darkModeProvider),
                onChanged: (value) async {
                  try {
                    await ref.read(darkModeProvider.notifier).set(value);
                  } catch (_) {
                    if (context.mounted) {
                      inform(
                        context,
                        'Could not save the theme. Please retry.',
                      );
                    }
                  }
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      onTap: () =>
                          ref.read(darkModeProvider.notifier).set(false),
                      child: AnimatedContainer(
                        duration: AppTokens.fast,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTokens.lightBackground,
                          borderRadius: BorderRadius.circular(
                            AppTokens.radiusMd,
                          ),
                          border: Border.all(
                            color: !ref.watch(darkModeProvider)
                                ? Theme.of(context).colorScheme.primary
                                : AppTokens.lightBorder,
                            width: !ref.watch(darkModeProvider) ? 1.8 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 22,
                              height: 22,
                              decoration: const BoxDecoration(
                                color: AppTokens.lightPrimary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Flexible(
                              child: Text(
                                'Light · Ivory',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppTokens.lightTextPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      onTap: () =>
                          ref.read(darkModeProvider.notifier).set(true),
                      child: AnimatedContainer(
                        duration: AppTokens.fast,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTokens.darkBackground,
                          borderRadius: BorderRadius.circular(
                            AppTokens.radiusMd,
                          ),
                          border: Border.all(
                            color: ref.watch(darkModeProvider)
                                ? Theme.of(context).colorScheme.primary
                                : AppTokens.darkBorder,
                            width: ref.watch(darkModeProvider) ? 1.8 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 22,
                              height: 22,
                              decoration: const BoxDecoration(
                                color: AppTokens.darkPrimary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Flexible(
                              child: Text(
                                'Dark · Obsidian',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppTokens.darkTextPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Navigation language',
                ),
                initialValue: ref.watch(languageProvider),
                items: const [
                  DropdownMenuItem(value: 'en', child: Text('English')),
                  DropdownMenuItem(value: 'hi', child: Text('हिन्दी')),
                ],
                onChanged: (value) async {
                  if (value == null) return;
                  try {
                    await ref.read(languageProvider.notifier).set(value);
                  } catch (_) {
                    if (context.mounted) {
                      inform(context, 'Could not save language. Please retry.');
                    }
                  }
                },
              ),
              const SizedBox(height: 12),
              const Text(
                'English and Hindi navigation are available. Full feature translations are scheduled for release QA.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        if (state.role == DemoRole.owner)
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Business profile',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 20),
                Text(
                  business.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  '${business.kind}\n${business.address}\n${business.phone}\nSlug: ${business.slug}\nCurrency: INR · Working hours: 9 AM–6 PM',
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: () => editRecord(
                    context,
                    title: 'Edit business profile',
                    fields: [
                      EditorField('Business name', initial: business.name),
                      EditorField(
                        'Phone',
                        initial: business.phone,
                        numeric: true,
                      ),
                      EditorField('Address', initial: business.address),
                    ],
                    onSave: (v) => ref
                        .read(demoProvider.notifier)
                        .updateBusiness(
                          business.copyWith(
                            name: v[0],
                            phone: v[1],
                            address: v[2],
                          ),
                        ),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit profile'),
                ),
                const SizedBox(height: 24),
                const Text('Brand colour'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  children: [
                    for (final color in const [
                      Color(0xff6246e5),
                      Color(0xff0369a1),
                      Color(0xff7c3aed),
                      Color(0xffc2410c),
                    ])
                      IconButton.filled(
                        tooltip:
                            'Set brand colour ${color.toARGB32().toRadixString(16)}',
                        style: IconButton.styleFrom(
                          backgroundColor: color,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          try {
                            ref
                                .read(demoProvider.notifier)
                                .updateBusiness(
                                  business.copyWith(color: color),
                                );
                          } catch (e) {
                            inform(
                              context,
                              e is StateError
                                  ? e.message.toString()
                                  : 'Unable to update branding.',
                            );
                          }
                        },
                        icon: Icon(
                          business.color == color
                              ? Icons.check
                              : Icons.circle_outlined,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        const SizedBox(height: 24),
        const Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'About this demo',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 8),
              Text(
                'ServiceSetu · Royal Indigo Edition\nBusiness records are fictional and live in memory. Reloading restores sample data. Theme and language preferences persist locally.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}
