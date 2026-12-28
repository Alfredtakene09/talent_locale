import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

final storePage = Uri.parse(
    'https://play.google.com/store/apps/details?id=com.monodebe.talentslocal');
final downloadPage =
    Uri.parse('https://talent-local-3ea09.web.app/telecharger.html');

/// Version installée, comparée à la dernière publiée (config/app).
class AppVersion {
  const AppVersion({this.build = 0, this.fromPlay = false, this.firestore});

  /// 0 : inconnue, rien n'est alors proposé.
  final int build;

  /// Google interdit à une app du Play Store de se mettre à jour ailleurs.
  final bool fromPlay;
  final FirebaseFirestore? firestore;

  static Future<AppVersion> read() async {
    try {
      final info = await const MethodChannel('talents_local/country')
          .invokeMapMethod<String, dynamic>('version');
      return AppVersion(
          // Un APK par type de processeur : Flutter ajoute 1000, 2000…
          build: info!['build'] % 1000,
          fromPlay: info['play']);
    } catch (e) {
      debugPrint('Version inconnue : $e');
      return const AppVersion();
    }
  }

  /// Page où prendre une version plus récente, ou null si l'app est à jour.
  Future<Uri?> update() async {
    if (build == 0) return null;
    try {
      final latest = await (firestore ?? FirebaseFirestore.instance)
          .doc('config/app')
          .get();
      final int last = latest.data()?[fromPlay ? 'play' : 'apk'] ?? 0;
      if (last <= build) return null;
      return fromPlay ? storePage : downloadPage;
    } catch (e) {
      debugPrint('Mise à jour non vérifiée : $e');
      return null;
    }
  }
}
