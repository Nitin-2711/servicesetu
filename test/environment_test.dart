import 'dart:async';

import 'package:flutter/material.dart';
import 'package:servicesetu/app/demo_bootstrap.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:servicesetu/main.dart' as app;

void main() {
  testWidgets('unconfigured launch does not silently enable demo', (
    tester,
  ) async {
    await app.main();
    await tester.pumpAndSettle();
    expect(
      find.textContaining('ServiceSetu is not configured'),
      findsOneWidget,
    );
    expect(find.text('Bareilly RO Care'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('bootstrap shows skeleton, storage error and successful retry', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final pending = Completer<SharedPreferences>();
    var attempts = 0;
    await tester.pumpWidget(
      DemoBootstrap(
        loadPreferences: () {
          attempts++;
          return attempts == 1
              ? pending.future
              : SharedPreferences.getInstance();
        },
      ),
    );
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    pending.completeError(StateError('Storage unavailable'));
    await tester.pumpAndSettle();
    expect(find.text('Could not load local preferences.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Bareilly RO Care'), findsOneWidget);
    expect(attempts, 2);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
