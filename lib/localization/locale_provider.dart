import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'supported_languages.dart';

const _localePreferenceKey = 'setu_locale';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw StateError('SharedPreferences must be overridden in main()');
});

final localeProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);

class LocaleController extends Notifier<Locale> {
  late SharedPreferences _preferences;

  @override
  Locale build() {
    _preferences = ref.watch(sharedPreferencesProvider);
    final savedCode = _preferences.getString(_localePreferenceKey);
    return languageForCode(savedCode ?? 'en').locale;
  }

  Future<void> setLocale(Locale locale) async {
    final language = languageForCode(locale.languageCode);
    state = language.locale;
    await _preferences.setString(_localePreferenceKey, language.code);
  }
}
