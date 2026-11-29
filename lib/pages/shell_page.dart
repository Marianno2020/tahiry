import 'package:flutter/material.dart';

import 'accueil_page.dart';
import 'bientot_page.dart';
import 'historique_page.dart';
import 'produits_page.dart';
import 'ventes_page.dart';

/// Écran principal avec la barre de navigation du bas :
/// Accueil · Produits · Ventes · Stock · Historique.
class ShellPage extends StatefulWidget {
  const ShellPage({super.key});

  @override
  State<ShellPage> createState() => _ShellPageState();
}

class _ShellPageState extends State<ShellPage> {
  int _index = 0; // Accueil par défaut

  // Les pages sont reconstruites à chaque changement d'onglet,
  // ce qui recharge les données depuis SQLite.
  Widget _page() => switch (_index) {
        0 => AccueilPage(onAller: (i) => setState(() => _index = i)),
        1 => const ProduitsPage(),
        2 => const VentesPage(),
        3 => const BientotPage(titre: 'Stock', icone: Icons.swap_horiz),
        _ => const HistoriquePage(),
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _page(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Accueil'),
          NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2),
              label: 'Produits'),
          NavigationDestination(
              icon: Icon(Icons.shopping_cart_outlined),
              selectedIcon: Icon(Icons.shopping_cart),
              label: 'Ventes'),
          NavigationDestination(
              icon: Icon(Icons.swap_horiz), label: 'Stock'),
          NavigationDestination(
              icon: Icon(Icons.history), label: 'Historique'),
        ],
      ),
    );
  }
}
