import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talents_local/countries.dart';

const _fallback = 'TD';

/// Pays du réseau mobile ou de la carte SIM, sinon de la langue du téléphone.
/// Ne demande pas la position.
Future<String> phoneCountry() async {
  String? code;
  try {
    code = await const MethodChannel('talents_local/country')
        .invokeMethod<String>('get');
  } catch (e) {
    debugPrint('Pays du réseau inconnu : $e');
  }
  for (final candidate in [
    code?.toUpperCase(),
    WidgetsBinding.instance.platformDispatcher.locale.countryCode,
  ]) {
    if (countries.containsKey(candidate)) return candidate!;
  }
  return _fallback;
}

/// Où l'utilisateur cherche des talents.
class Zone extends ChangeNotifier {
  Zone(this._prefs, this.home);
  static const _countryKey = 'zone_country', _regionKey = 'zone_region';
  static const _world = 'world';
  final SharedPreferences _prefs;

  /// Pays où se trouve le téléphone.
  final String home;

  /// Tant que rien n'est choisi, suit le téléphone d'un pays à l'autre.
  late String _choice = _prefs.getString(_countryKey) ?? home;
  late String? _region = _prefs.getString(_regionKey);

  /// null : le monde entier.
  String? get country => countries.containsKey(_choice) ? _choice : null;

  /// null : tout le pays.
  String? get region => _region;

  void chooseCountry(String? code) {
    _choice = code ?? _world;
    _prefs.setString(_countryKey, _choice);
    chooseRegion(null);
  }

  void chooseRegion(String? region) {
    _region = region;
    if (region == null) {
      _prefs.remove(_regionKey);
    } else {
      _prefs.setString(_regionKey, region);
      // Une région n'a de sens que dans son pays.
      _prefs.setString(_countryKey, _choice);
    }
    notifyListeners();
  }
}
