import 'package:flutter/material.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/screens/directory_screen.dart';
import 'package:talents_local/screens/my_talent_screen.dart';
import 'package:talents_local/screens/news_screen.dart';
import 'package:talents_local/widgets/app_menu.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _scaffold = GlobalKey<ScaffoldState>();
  int _index = 0;

  /// Le fil ne se charge qu'à sa première ouverture.
  bool _newsOpened = false;

  void _openTab(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _index = index;
      if (index == 1) _newsOpened = true;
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
              _newsOpened ? const NewsScreen() : const SizedBox.shrink(),
              const MyTalentScreen(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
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
                icon: Icon(Icons.star_outline),
                selectedIcon: Icon(Icons.star),
                label: context.tr('Mon talent'),
              ),
            ],
          ),
        ),
      );
}
