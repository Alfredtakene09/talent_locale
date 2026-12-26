import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talents_local/firebase_options.dart';
import 'package:talents_local/screens/home_shell.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/services/favorites.dart';
import 'package:talents_local/services/photos.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/theme.dart';
import 'package:url_launcher/url_launcher.dart';

/// Ouvre un lien dans une autre app ; false si aucune ne convient.
typedef OpenLink = Future<bool> Function(Uri uri);

/// Propose un texte aux autres apps du téléphone.
typedef ShareText = Future<void> Function(String text);

Future<void> _shareText(String text) =>
    SharePlus.instance.share(ShareParams(text: text));

Future<bool> _openLink(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseOptions);
  final photos = Photos();
  runApp(MyApp(
    auth: AuthService(),
    photos: photos,
    profiles: ProfileService(photos: photos),
    favorites: Favorites(await SharedPreferences.getInstance()),
  ));
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.auth,
    required this.photos,
    required this.profiles,
    required this.favorites,
    this.openLink = _openLink,
    this.shareText = _shareText,
  });

  final AuthService auth;
  final Photos photos;
  final ProfileService profiles;
  final Favorites favorites;
  final OpenLink openLink;
  final ShareText shareText;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: auth),
        Provider.value(value: photos),
        Provider.value(value: profiles),
        ChangeNotifierProvider.value(value: favorites),
        Provider.value(value: openLink),
        Provider.value(value: shareText),
      ],
      child: MaterialApp(
        title: 'Talents Locaux',
        debugShowCheckedModeBanner: false,
        theme: appTheme(Brightness.light),
        darkTheme: appTheme(Brightness.dark),
        home: const HomeShell(),
      ),
    );
  }
}
