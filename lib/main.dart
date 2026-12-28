import 'dart:typed_data';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talents_local/firebase_options.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/screens/home_shell.dart';
import 'package:talents_local/services/app_version.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/services/favorites.dart';
import 'package:talents_local/services/moderation_service.dart';
import 'package:talents_local/services/photos.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/services/zone.dart';
import 'package:talents_local/theme.dart';
import 'package:url_launcher/url_launcher.dart';

/// Ouvre un lien dans une autre app ; false si aucune ne convient.
typedef OpenLink = Future<bool> Function(Uri uri);

/// Propose un texte, et une image PNG, aux autres apps du téléphone.
typedef ShareText = Future<void> Function(String text, {Uint8List? image});

Future<void> _shareText(String text, {Uint8List? image}) =>
    SharePlus.instance.share(ShareParams(
      text: text,
      files:
          image == null ? null : [XFile.fromData(image, mimeType: 'image/png')],
      fileNameOverrides: image == null ? null : ['talents-locaux.png'],
    ));

/// Propose de noter l'app. Google décide de montrer ou non sa fenêtre.
typedef AskReview = Future<void> Function();

Future<void> _askReview() async {
  try {
    final review = InAppReview.instance;
    if (await review.isAvailable()) await review.requestReview();
  } catch (e) {
    debugPrint('Avis Play Store impossible : $e');
  }
}

Future<bool> _openLink(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseOptions);
  final photos = Photos();
  final prefs = await SharedPreferences.getInstance();
  final profiles = ProfileService(photos: photos);
  runApp(MyApp(
    auth: AuthService(),
    photos: photos,
    profiles: profiles,
    moderation: ModerationService(profiles: profiles),
    favorites: Favorites(prefs),
    blocked: Blocked(prefs),
    language: Language(prefs),
    zone: Zone(prefs, await phoneCountry()),
    version: await AppVersion.read(),
  ));
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.auth,
    required this.photos,
    required this.profiles,
    required this.moderation,
    required this.favorites,
    required this.blocked,
    required this.language,
    required this.zone,
    this.version = const AppVersion(),
    this.askReview = _askReview,
    this.openLink = _openLink,
    this.shareText = _shareText,
  });

  final AuthService auth;
  final Photos photos;
  final ProfileService profiles;
  final ModerationService moderation;
  final Favorites favorites;
  final Blocked blocked;
  final Language language;
  final Zone zone;
  final AppVersion version;
  final AskReview askReview;
  final OpenLink openLink;
  final ShareText shareText;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: auth),
        Provider.value(value: photos),
        Provider.value(value: profiles),
        Provider.value(value: moderation),
        ChangeNotifierProvider.value(value: favorites),
        ChangeNotifierProvider.value(value: blocked),
        ChangeNotifierProvider.value(value: language),
        ChangeNotifierProvider.value(value: zone),
        Provider.value(value: version),
        Provider.value(value: askReview),
        Provider.value(value: openLink),
        Provider.value(value: shareText),
      ],
      child: Consumer<Language>(
          builder: (_, language, child) => MaterialApp(
                locale: language.locale,
                supportedLocales: languages.keys.map(Locale.new),
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                title: 'Talents Locaux',
                debugShowCheckedModeBanner: false,
                theme: appTheme(Brightness.light),
                darkTheme: appTheme(Brightness.dark),
                home: const HomeShell(),
              )),
    );
  }
}
