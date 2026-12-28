import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/main.dart';
import 'package:talents_local/screens/admin_screen.dart';
import 'package:talents_local/screens/blocked_screen.dart';
import 'package:talents_local/screens/favorites_screen.dart';
import 'package:talents_local/screens/help_screen.dart';
import 'package:talents_local/screens/terms_screen.dart';
import 'package:talents_local/services/app_version.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/services/favorites.dart';
import 'package:talents_local/theme.dart';
import 'package:talents_local/widgets/common.dart';
import 'package:talents_local/contact.dart';

final privacyPolicy =
    Uri.parse('https://talent-local-3ea09.web.app/confidentialite.html');

// Mêmes coordonnées dans site/confidentialite.html.
const _contactEmail = adminEmail;
const _contactPhone = '+23561565720';

/// Ouvre le menu. Les onglets ont parfois leur propre Scaffold : le menu est
/// sur le plus haut, celui de HomeShell.
class MenuButton extends StatelessWidget {
  const MenuButton({super.key, this.color});
  final Color? color;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: context.tr('Menu'),
        color: color,
        icon: const Icon(Icons.menu),
        onPressed: () =>
            context.findRootAncestorStateOfType<ScaffoldState>()!.openDrawer(),
      );
}

/// Change la langue de l'app, depuis un en-tête vert.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    final current = Localizations.localeOf(context).languageCode;
    return PopupMenuButton<String>(
      tooltip: context.tr('Changer de langue'),
      icon: const Icon(Icons.language, color: Colors.white),
      initialValue: current,
      onSelected: context.read<Language>().choose,
      itemBuilder: (_) => [
        for (final MapEntry(key: code, value: name) in languages.entries)
          CheckedPopupMenuItem(
            value: code,
            checked: code == current,
            child: Text(name),
          ),
      ],
    );
  }
}

/// Menu de navigation, du côté où commence la lecture.
class AppMenu extends StatelessWidget {
  const AppMenu({super.key, required this.tab, required this.onOpenTab});
  final int tab;
  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<Favorites>().count;
    final colors = Theme.of(context).colorScheme;

    Widget item(IconData icon, String label, VoidCallback onTap,
            {bool selected = false, Widget? trailing}) =>
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: ListTile(
            selected: selected,
            selectedTileColor: colors.secondaryContainer,
            selectedColor: colors.onSecondaryContainer,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            leading: Icon(icon),
            title: Text(label),
            trailing: trailing,
            onTap: () {
              Navigator.pop(context);
              onTap();
            },
          ),
        );
    void push(Widget screen) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

    return Drawer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: brandColor,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 8, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const _Logo(),
                      const Spacer(),
                      const LanguageButton(),
                      IconButton(
                        tooltip: context.tr('Fermer le menu'),
                        color: Colors.white,
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    Text(
                      'Talents Locaux',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(color: Colors.white),
                    ),
                    Text(
                      context.tr('Trouvez la bonne personne près de vous'),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(children: [
                item(Icons.home_outlined, context.tr('Accueil'),
                    () => onOpenTab(0),
                    selected: tab == 0),
                item(Icons.campaign_outlined, context.tr('Nouveautés'),
                    () => onOpenTab(1),
                    selected: tab == 1),
                item(Icons.person_search_outlined, context.tr('Je cherche'),
                    () => onOpenTab(2),
                    selected: tab == 2),
                item(Icons.star_outline, context.tr('Mon talent'),
                    () => onOpenTab(3),
                    selected: tab == 3),
                item(Icons.favorite_border, context.tr('Mes favoris'),
                    () => push(const FavoritesScreen()),
                    trailing: favorites == 0 ? null : Text('$favorites')),
                if (context.watch<Blocked>().count > 0)
                  item(Icons.block, context.tr('Talents bloqués'),
                      () => push(const BlockedScreen())),
                if (context.read<AuthService>().isAdmin)
                  item(
                      Icons.admin_panel_settings_outlined,
                      context.tr('Administration'),
                      () => push(const AdminScreen())),
                const Divider(indent: 20, endIndent: 20),
                item(Icons.help_outline, context.tr('Aide et conseils'),
                    () => push(const HelpScreen())),
                item(Icons.gavel_outlined, context.tr('Règles d\'utilisation'),
                    () => push(const TermsScreen())),
                item(Icons.privacy_tip_outlined, context.tr('Confidentialité'),
                    () => _openPrivacy(context)),
                // Seul un téléphone qui a pris l'app sur le Play Store peut l'y
                // noter. Google demande d'ouvrir la page depuis un bouton.
                if (context.read<AppVersion>().fromPlay)
                  item(Icons.star_rate_outlined, context.tr('Noter l\'app'),
                      () => openLink(context, storePage, '$storePage')),
                item(Icons.info_outline, context.tr('À propos'),
                    () => _showAbout(context)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openPrivacy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = context.tr('Page à consulter : {}', [privacyPolicy]);
    var opened = false;
    try {
      opened = await context.read<OpenLink>()(privacyPolicy);
    } catch (e) {
      debugPrint('Lien non ouvert : $e');
    }
    if (!opened) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _showAbout(BuildContext context) => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Center(child: _Logo()),
          title: const Text('Talents Locaux'),
          scrollable: true,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(context.tr(
                  'Talents Locaux est l\'annuaire des talents près de chez vous, au Tchad et dans le monde. '
                  'Trouvez un artisan, un artiste ou un professionnel '
                  'et contactez-le directement, sans créer de compte.'
                  '\n\n'
                  'Vous avez un talent ? Publiez votre fiche, vos photos et '
                  'vos activités.')),
              SectionTitle(context.tr('Nous contacter')),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.mail_outline),
                title: const Text(_contactEmail),
                onTap: () =>
                    openLink(context, mailLink(_contactEmail), _contactEmail),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.call_outlined),
                title: const Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text('+235 61 56 57 20',
                      textDirection: TextDirection.ltr),
                ),
                onTap: () =>
                    openLink(context, callLink(_contactPhone), _contactPhone),
              ),
              const SizedBox(height: 8),
              Text(context.tr('Une application Fredev'),
                  textAlign: TextAlign.center),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.tr('Fermer')),
            ),
          ],
        ),
      );
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) => Container(
        width: 64,
        height: 64,
        // Le liseré détache le logo vert de l'en-tête vert.
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Image.asset('assets/logo.png', excludeFromSemantics: true),
      );
}
