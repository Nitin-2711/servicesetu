import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/routing/app_router.dart';
import '../core/theme/app_theme.dart';
import '../features/settings/preferences.dart';
import '../shared/data/demo_store.dart';

class ServiceSetuApp extends ConsumerWidget {
  const ServiceSetuApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(demoProvider.select((s) => s.business.color));
    return MaterialApp.router(
      title: 'ServiceSetu · Service business workspace',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(dark: false, brand: brand),
      darkTheme: AppTheme.build(dark: true, brand: brand),
      themeMode: ref.watch(darkModeProvider) ? ThemeMode.dark : ThemeMode.light,
      themeAnimationDuration: const Duration(milliseconds: 340),
      themeAnimationCurve: Curves.easeOutCubic,
      locale: Locale(ref.watch(languageProvider)),
      supportedLocales: const [Locale('en'), Locale('hi')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
