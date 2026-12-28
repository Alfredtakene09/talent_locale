import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/main.dart';
import 'package:talents_local/screens/favorites_screen.dart';
import 'package:talents_local/screens/help_screen.dart';
import 'package:talents_local/services/favorites.dart';
import 'package:talents_local/theme.dart';

final privacyPolicy =
    Uri.parse('https://talent-local-3ea09.web.app/confidentialite.html');

/// Ouvre le menu. Les onglets ont parfois leur propre Scaffold : le menu est
/// sur le plus haut, celui de HomeShell.
class MenuButton extends StatelessWidget {
  const MenuButton({super.key, this.color});
  final Color? color;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Menu',
        color: color,
        icon: const Icon(Icons.menu),
        onPressed: () =>
            context.findRootAncestorStateOfType<ScaffoldState>()!.openDrawer(),
      );
}

/// Menu de gauche.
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
                padding: const EdgeInsets.fromLTRB(20, 12, 8, 20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _Logo(),
                          const SizedBox(height: 12),
                          Text(
                            'Talents Locaux',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(color: Colors.white),
                          ),
                          const Text(
                            'Trouvez la bonne personne près de vous',
                            style: TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Fermer le menu',
                      color: Colors.white,
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 12),
              children: [
                item(Icons.home_outlined, 'Accueil', () => onOpenTab(0),
                    selected: tab == 0),
                item(Icons.star_outline, 'Mon talent', () => onOpenTab(1),
                    selected: tab == 1),
                item(Icons.favorite_border, 'Mes favoris',
                    () => push(const FavoritesScreen()),
                    trailing: favorites == 0 ? null : Text('$favorites')),
                const Divider(indent: 20, endIndent: 20),
                item(Icons.help_outline, 'Aide et conseils',
                    () => push(const HelpScreen())),
                item(Icons.privacy_tip_outlined, 'Confidentialité',
                    () => _openPrivacy(context)),
                item(Icons.info_outline, 'À propos', () => _showAbout(context)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openPrivacy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await context.read<OpenLink>()(privacyPolicy);
    } catch (e) {
      debugPrint('Lien non ouvert : $e');
    }
    if (!opened) {
      messenger.showSnackBar(
          SnackBar(content: Text('Page à consulter : $privacyPolicy')));
    }
  }

  void _showAbout(BuildContext context) => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const _Logo(),
          title: const Text('Talents Locaux'),
          content: const Text(
            'L\'annuaire des talents du Tchad.\nUne application Fredev.',
            textAlign: TextAlign.center,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer'),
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
