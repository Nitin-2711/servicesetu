import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final preferencesProvider = Provider<SharedPreferences>(
  (ref) => throw StateError('Preferences must be initialized.'),
);
final darkModeProvider = NotifierProvider<DarkMode, bool>(DarkMode.new);

class DarkMode extends Notifier<bool> {
  @override
  bool build() => ref.read(preferencesProvider).getBool('darkMode') ?? false;
  Future<void> set(bool value) async {
    await ref.read(preferencesProvider).setBool('darkMode', value);
    state = value;
  }
}

final languageProvider = NotifierProvider<Language, String>(Language.new);

class Language extends Notifier<String> {
  @override
  String build() => ref.read(preferencesProvider).getString('language') ?? 'en';
  Future<void> set(String value) async {
    await ref.read(preferencesProvider).setString('language', value);
    state = value;
  }
}
