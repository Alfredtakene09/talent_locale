import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/screens/home_shell.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/services/photos.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/theme.dart';
import 'package:url_launcher/url_launcher.dart';

/// Ouvre un lien dans une autre app ; false si aucune ne convient.
typedef OpenLink = Future<bool> Function(Uri uri);

Future<bool> _openLink(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  final photos = Photos();
  runApp(MyApp(
    auth: AuthService(),
    photos: photos,
    profiles: ProfileService(photos: photos),
  ));
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.auth,
    required this.photos,
    required this.profiles,
    this.openLink = _openLink,
  });

  final AuthService auth;
  final Photos photos;
  final ProfileService profiles;
  final OpenLink openLink;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: auth),
        Provider.value(value: photos),
        Provider.value(value: profiles),
        Provider.value(value: openLink),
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
