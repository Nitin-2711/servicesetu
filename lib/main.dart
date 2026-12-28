import 'package:flutter/material.dart';

import 'app/demo_bootstrap.dart';
import 'app/production_bootstrap.dart';
import 'core/config/environment.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Environment.isDemo) {
    runApp(const DemoBootstrap());
    return;
  }
  if (Environment.isProduction && Environment.hasSupabaseConfig) {
    runApp(const ProductionBootstrap());
    return;
  }
  runApp(
    const MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'ServiceSetu is not configured.\n\nRun local demo with --dart-define=APP_MODE=demo,\nor configure production with --dart-define=APP_MODE=production, SUPABASE_URL and SUPABASE_ANON_KEY.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    ),
  );
}
