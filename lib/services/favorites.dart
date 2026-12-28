import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Talents choisis par le visiteur, sur ce téléphone et sans compte.
abstract class _SavedTalents extends ChangeNotifier {
  _SavedTalents(this._prefs, this._key);
  final String _key;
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

class Favorites extends _SavedTalents {
  Favorites(SharedPreferences prefs) : super(prefs, 'favorites');
}

/// Talents que le visiteur ne veut plus voir.
class Blocked extends _SavedTalents {
  Blocked(SharedPreferences prefs) : super(prefs, 'blocked');
}
