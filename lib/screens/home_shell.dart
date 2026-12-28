import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/screens/directory_screen.dart';
import 'package:talents_local/screens/my_talent_screen.dart';
import 'package:talents_local/screens/news_screen.dart';
import 'package:talents_local/screens/requests_screen.dart';
import 'package:talents_local/services/app_version.dart';
import 'package:talents_local/widgets/app_menu.dart';
import 'package:talents_local/widgets/common.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _scaffold = GlobalKey<ScaffoldState>();
  int _index = 0;

  /// Ces pages ne se chargent qu'à leur première ouverture.
  final _opened = <int>{};

  /// Où prendre une nouvelle version, s'il y en a une.
  Uri? _update;

  @override
  void initState() {
    super.initState();
    context.read<AppVersion>().update().then((page) {
      if (mounted && page != null) setState(() => _update = page);
    });
  }

  void _openTab(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _index = index;
      _opened.add(index);
    });
  }

  @override
  Widget build(BuildContext context) => PopScope(
        // Retour Android : ferme le menu, puis l'accueil, puis la sortie.
        canPop: _index == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          if (_scaffold.currentState!.isDrawerOpen) {
            _scaffold.currentState!.closeDrawer();
          } else {
            _openTab(0);
          }
        },
        child: Scaffold(
          key: _scaffold,
          drawer: AppMenu(tab: _index, onOpenTab: _openTab),
          body: IndexedStack(
            index: _index,
            children: [
              const DirectoryScreen(),
              _opened.contains(1)
                  ? const NewsScreen()
                  : const SizedBox.shrink(),
              _opened.contains(2)
                  ? const RequestsScreen()
                  : const SizedBox.shrink(),
              const MyTalentScreen(),
            ],
          ),
          bottomNavigationBar:
              Column(mainAxisSize: MainAxisSize.min, children: [
            if (_update case final page?)
              _UpdateBar(page, onClose: () => setState(() => _update = null)),
            NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _openTab,
              destinations: [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: context.tr('Accueil'),
                ),
                NavigationDestination(
                  icon: Icon(Icons.campaign_outlined),
                  selectedIcon: Icon(Icons.campaign),
                  label: context.tr('Nouveautés'),
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_search_outlined),
                  selectedIcon: Icon(Icons.person_search),
                  label: context.tr('Je cherche'),
                ),
                NavigationDestination(
                  icon: Icon(Icons.star_outline),
                  selectedIcon: Icon(Icons.star),
                  label: context.tr('Mon talent'),
                ),
              ],
            ),
          ]),
        ),
      );
}

class _UpdateBar extends StatelessWidget {
  const _UpdateBar(this.page, {required this.onClose});
  final Uri page;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.secondaryContainer,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: 16),
        child: Row(children: [
          Expanded(
            child: Text(context.tr('Une nouvelle version est disponible.'),
                style: TextStyle(color: colors.onSecondaryContainer)),
          ),
          TextButton(
            onPressed: () => openLink(context, page, '$page'),
            child: Text(context.tr('Mettre à jour')),
          ),
          IconButton(
            tooltip: context.tr('Plus tard'),
            icon: const Icon(Icons.close),
            onPressed: onClose,
          ),
        ]),
      ),
    );
  }
}
