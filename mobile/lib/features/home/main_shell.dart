import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.child});
  final Widget child;

  static const _tabs = [
    _Tab('/home',      Icons.home_outlined,         Icons.home,             'Accueil'),
    _Tab('/search',    Icons.search,                Icons.search,           'Recherche'),
    _Tab('/map',       Icons.map_outlined,          Icons.map,              'Carte'),
    _Tab('/assistant', Icons.auto_awesome_outlined, Icons.auto_awesome,     'IA'),
    _Tab('/favorites', Icons.favorite_border,       Icons.favorite,         'Favoris'),
    _Tab('/profile',   Icons.person_outline,        Icons.person,           'Profil'),
  ];

  int _indexFor(BuildContext context) {
    final loc = GoRouterState.of(context).matchedLocation;
    return _tabs.indexWhere((t) => loc.startsWith(t.path)).clamp(0, _tabs.length - 1);
  }

  @override
  Widget build(BuildContext context) {
    final idx = _indexFor(context);
    return Scaffold(
      body: child,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: idx,
        onTap: (i) => context.go(_tabs[i].path),
        items: _tabs.map((t) => BottomNavigationBarItem(
          icon: Icon(t.icon),
          activeIcon: Icon(t.activeIcon),
          label: t.label,
        )).toList(),
      ),
    );
  }
}

class _Tab {
  const _Tab(this.path, this.icon, this.activeIcon, this.label);
  final String path;
  final IconData icon;
  final IconData activeIcon;
  final String label;
}
