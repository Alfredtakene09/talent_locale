import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Talents gardés par le visiteur, sur ce téléphone et sans compte.
class Favorites extends ChangeNotifier {
  Favorites(this._prefs);
  static const _key = 'favorites';
  final SharedPreferences _prefs;

  late final Set<String> _uids = {...?_prefs.getStringList(_key)};

  Iterable<String> get uids => _uids.toList();

  int get count => _uids.length;

  bool contains(String uid) => _uids.contains(uid);

  void toggle(String uid) {
    if (!_uids.remove(uid)) _uids.add(uid);
    _prefs.setStringList(_key, _uids.toList());
    notifyListeners();
  }
}
