import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme/app_theme.dart';
import '../features/settings/preferences.dart';
import 'servicesetu_app.dart';

/// Initializes local preferences before rendering the workspace. Demo records
/// never depend on network availability. Preference failures have an explicit retry.
class DemoBootstrap extends StatefulWidget {
  const DemoBootstrap({
    super.key,
    this.loadPreferences = SharedPreferences.getInstance,
  });
  final Future<SharedPreferences> Function() loadPreferences;
  @override
  State<DemoBootstrap> createState() => _DemoBootstrapState();
}

class _DemoBootstrapState extends State<DemoBootstrap> {
  late Future<SharedPreferences> preferences = widget.loadPreferences();
  @override
  Widget build(BuildContext context) => FutureBuilder<SharedPreferences>(
    future: preferences,
    builder: (context, snapshot) {
      if (snapshot.hasData) {
        return ProviderScope(
          overrides: [
            preferencesProvider.overrideWithValue(snapshot.requireData),
          ],
          child: const ServiceSetuApp(),
        );
      }
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(dark: false, brand: const Color(0xff047857)),
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: snapshot.hasError
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.error_outline, size: 36),
                            const SizedBox(height: 16),
                            const Text('Could not load local preferences.'),
                            const SizedBox(height: 8),
                            const Text(
                              'Allow local storage, then retry. Your demo does not need an internet connection.',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 20),
                            FilledButton(
                              onPressed: () => setState(() {
                                preferences = widget.loadPreferences();
                              }),
                              child: const Text('Retry'),
                            ),
                          ],
                        )
                      : Semantics(
                          label: 'Loading ServiceSetu demo workspace',
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'ServiceSetu',
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 20),
                              const LinearProgressIndicator(),
                              const SizedBox(height: 24),
                              for (var i = 0; i < 3; i++)
                                Container(
                                  height: 72,
                                  margin: const EdgeInsets.only(bottom: 16),
                                  decoration: BoxDecoration(
                                    color: const Color(0xffe8eeea),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                            ],
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
