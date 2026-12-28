# ServiceSetu

One Flutter application for local service businesses. Phase 1 is a local-only interactive demo with fictional Indian data, two independent businesses and four roles.

```sh
flutter pub get
flutter run -d chrome --dart-define=APP_MODE=demo
```

To use a connected Android/iOS device, replace `chrome` with its ID from `flutter devices`.

```sh
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
flutter build web --dart-define=APP_MODE=demo
```

Demo records reset on reload; theme and navigation language persist. Use the role and identity selectors to follow a booking: owner confirms and assigns → assigned technician accepts, inspects and quotes → customer approves → technician completes → owner/technician records partial or full payment. Every write is local. No messages, real bookings or payments are sent.

The app deliberately refuses to start the demo without `APP_MODE=demo`. Production is not implemented. Do not treat local role guards as backend authorization.

See PROJECT_STATE.md for scope and verification.
