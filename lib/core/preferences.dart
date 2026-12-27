import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'l10n.dart';

/// Tema, dil ve tanitim tercihi. Gizli bilgi tutmaz.
class Preferences extends ChangeNotifier {
  Preferences(this._store) {
    theme = ThemeMode.values.asNameMap()[_store.getString('theme')] ?? ThemeMode.system;
    final language = _store.getString('language') ?? (WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'tr' ? 'tr' : 'en');
    isEnglish = language == 'en';
    onboarded = _store.getBool('onboarded') ?? false;
  }
  final SharedPreferences _store;
  late ThemeMode theme;
  late bool onboarded;

  void setTheme(ThemeMode value) {
    theme = value;
    _store.setString('theme', value.name);
    notifyListeners();
  }

  void setEnglish(bool value) {
    isEnglish = value;
    _store.setString('language', value ? 'en' : 'tr');
    notifyListeners();
  }

  void finishOnboarding() {
    onboarded = true;
    _store.setBool('onboarded', true);
    notifyListeners();
  }
}
