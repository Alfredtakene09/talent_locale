import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talents_local/translations.dart';

/// Le français d'abord : c'est la langue de secours.
const languages = {'fr': 'Français', 'ar': 'العربية', 'en': 'English'};

/// Langue choisie sur ce téléphone.
class Language extends ChangeNotifier {
  Language(this._prefs);
  static const _key = 'language';
  final SharedPreferences _prefs;

  /// null tant que rien n'est choisi : l'app suit la langue du téléphone.
  late String? _code = _prefs.getString(_key);

  Locale? get locale => languages.containsKey(_code) ? Locale(_code!) : null;

  void choose(String code) {
    _code = code;
    _prefs.setString(_key, code);
    notifyListeners();
  }
}

extension Translate on BuildContext {
  /// [french] dans la langue de l'app ; chaque {} reçoit la valeur suivante.
  String tr(String french, [List<Object> values = const []]) {
    final translation = translations[french];
    final text = switch (Localizations.localeOf(this).languageCode) {
      'ar' => translation?.$1,
      'en' => translation?.$2,
      _ => null,
    };
    var next = 0;
    return (text ?? french).replaceAllMapped('{}', (_) => '${values[next++]}');
  }
}
