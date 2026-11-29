import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../database/db_helper.dart';
import '../models/produit.dart';
import '../models/statistiques.dart';
import '../widgets/tahiry_widgets.dart';
import 'produit_detail_page.dart';
import 'produit_form_page.dart';

/// Tableau de bord : ventes du jour, graphique de la semaine, produits en
/// alerte et derniers mouvements.
class AccueilPage extends StatefulWidget {
  /// Permet de changer d'onglet :
  /// 0 Accueil · 1 Produits · 2 Ventes · 3 Stock · 4 Historique.
  final void Function(int index) onAller;
  const AccueilPage({super.key, required this.onAller});

  @override
  State<AccueilPage> createState() => _AccueilPageState();
}

class _AccueilPageState extends State<AccueilPage> {
  final _db = DbHelper.instance;

  Statistiques? _stats;
  List<int> _semaine = List<int>.filled(7, 0);
  List<Produit> _alertes = [];
  List<Map<String, Object?>> _mouvements = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    final stats = await _db.statistiques();
    final semaine = await _db.ventesSemaine();
    final alertes = await _db.produitsEnAlerte();
    final mouvements = await _db.historique(limite: 4);
    if (!mounted) return;
    setState(() {
      _stats = stats;
      _semaine = semaine;
      _alertes = alertes;
      _mouvements = mouvements;
    });
  }

  Future<void> _ajouterProduit() async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => const ProduitFormPage()));
    _charger();
  }

  Future<void> _ouvrirProduit(Produit p) async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => ProduitDetailPage(produitId: p.id!)));
    _charger();
  }

  @override
  Widget build(BuildContext context) {
    final s = _stats;
    final maintenant = DateTime.now();
    final salutation = maintenant.hour < 18 ? 'Bonjour' : 'Bonsoir';
    final date = dateLongue(maintenant);

    return Column(
      children: [
        const TahiryHeader(),
        Expanded(
          child: s == null
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _charger,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text(salutation,
                          style: const TextStyle(
                              color: kBleu,
                              fontSize: 24,
                              fontWeight: FontWeight.w800)),
                      Text(date[0].toUpperCase() + date.substring(1),
                          style: const TextStyle(color: Colors.black54)),
                      const SizedBox(height: 14),
                      _carteVentes(s),
                      const SizedBox(height: 12),
                      Row(children: [
                        _petiteCarte(Icons.inventory_2, '${s.nbProduits}',
                            'Produits', kBleu,
                            onTap: () => widget.onAller(1)),
                        const SizedBox(width: 10),
                        _petiteCarte(
                            Icons.account_balance_wallet,
                            ariary(s.valeurStock),
                            'Valeur du stock',
                            const Color(0xFF6A1B9A)),
                        const SizedBox(width: 10),
                        _petiteCarte(
                            Icons.warning_amber_rounded,
                            '${s.nbAlertes}',
                            'En alerte',
                            s.nbAlertes > 0 ? kRouge : kVert),
                      ]),
                      const SizedBox(height: 16),
                      Row(children: [
                        _action(Icons.shopping_cart, 'Nouvelle\nvente',
                            () => widget.onAller(2)),
                        const SizedBox(width: 10),
                        _action(Icons.move_to_inbox, 'Entrée\nde stock',
                            () => widget.onAller(3)),
                        const SizedBox(width: 10),
                        _action(Icons.add_box, 'Ajouter\nun produit',
                            _ajouterProduit),
                      ]),
                      const SizedBox(height: 20),
                      _titre('7 derniers jours',
                          droite: ariary(_semaine.fold(0, (a, b) => a + b))),
                      const SizedBox(height: 8),
                      _graphique(),
                      const SizedBox(height: 20),
                      _titre('Stock faible ou épuisé'),
                      _blocAlertes(),
                      const SizedBox(height: 20),
                      _titre('Derniers mouvements',
                          action: 'Voir tout >',
                          onAction: () => widget.onAller(4)),
                      _blocMouvements(),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  /// Grande carte « Ventes du jour » avec comparaison à hier.
  Widget _carteVentes(Statistiques s) {
    final hierZero = s.ventesHier == 0;
    final pct = hierZero
        ? 0
        : ((s.ventesDuJour - s.ventesHier) * 100 / s.ventesHier).round();

    return InkWell(
      onTap: () => widget.onAller(2),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFF0D47A1), Color(0xFF42A5F5)]),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Ventes du jour',
                    style: TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(ariary(s.ventesDuJour),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 6),
                Text(
                  '${s.nbVentesDuJour} vente${s.nbVentesDuJour > 1 ? 's' : ''} aujourd’hui',
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(
                      hierZero || pct == 0
                          ? Icons.remove
                          : (pct > 0
                              ? Icons.arrow_upward
                              : Icons.arrow_downward),
                      color: Colors.white,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      hierZero
                          ? 'Hier : 0 Ar'
                          : '${pct > 0 ? '+' : ''}$pct % vs hier',
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ]),
                ),
              ],
            ),
          ),
          const Icon(Icons.trending_up, color: Colors.white54, size: 52),
        ]),
      ),
    );
  }

  Widget _petiteCarte(IconData icone, String valeur, String libelle, Color c,
      {VoidCallback? onTap}) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: c.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icone, color: c, size: 24),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(valeur,
                    style: TextStyle(
                        color: c, fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              Text(libelle,
                  style: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _action(IconData icone, String texte, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: kBleuClair,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(children: [
            Icon(icone, color: kBleu, size: 28),
            const SizedBox(height: 6),
            Text(texte,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: kBleu, fontSize: 12, fontWeight: FontWeight.w700)),
          ]),
        ),
      ),
    );
  }

  Widget _titre(String texte,
      {String? action, VoidCallback? onAction, String? droite}) {
    return Row(children: [
      Expanded(
        child: Text(texte,
            style: const TextStyle(
                color: kBleu, fontSize: 16, fontWeight: FontWeight.w800)),
      ),
      if (droite != null)
        Text(droite,
            style: const TextStyle(
                color: Colors.black54, fontWeight: FontWeight.w600)),
      if (action != null)
        TextButton(onPressed: onAction, child: Text(action)),
    ]);
  }

  /// Histogramme des ventes des 7 derniers jours (sans bibliothèque externe).
  Widget _graphique() {
    final max = _semaine.fold(0, (m, v) => v > m ? v : m);
    final auj = DateTime.now();

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
      decoration: BoxDecoration(
        color: kBleuClair.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: SizedBox(
        height: 130,
        child: max == 0
            ? const Center(
                child: Text('Aucune vente sur les 7 derniers jours.',
                    style: TextStyle(color: Colors.black54)),
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(7, (i) {
                  final v = _semaine[i];
                  final jour = auj.subtract(Duration(days: 6 - i));
                  final estAujourdhui = i == 6;
                  final hauteur = 4 + 76 * v / max;
                  return Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (v > 0)
                          Text(abrege(v),
                              style: const TextStyle(
                                  fontSize: 10, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Container(
                          height: hauteur,
                          margin: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: estAujourdhui
                                ? kBleu
                                : kBleu.withValues(alpha: 0.35),
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6)),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(jourCourt(jour),
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: estAujourdhui
                                    ? FontWeight.w800
                                    : FontWeight.w500)),
                      ],
                    ),
                  );
                }),
              ),
      ),
    );
  }

  Widget _blocAlertes() {
    if (_alertes.isEmpty) {
      return Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: kVert.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(children: [
          Icon(Icons.check_circle, color: kVert),
          SizedBox(width: 10),
          Expanded(child: Text('Tous vos produits ont un stock suffisant.')),
        ]),
      );
    }

    final visibles = _alertes.take(5).toList();
    return Column(
      children: [
        for (final p in visibles)
          ListTile(
            contentPadding: EdgeInsets.zero,
            onTap: () => _ouvrirProduit(p),
            leading: ProduitImage(chemin: p.imagePath, taille: 44),
            title: Text(p.nom,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(p.statut.libelle,
                style: TextStyle(color: p.statut.couleur)),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('${p.quantite} u.',
                  style: TextStyle(
                      color: p.statut.couleur,
                      fontWeight: FontWeight.w800,
                      fontSize: 15)),
              const SizedBox(width: 4),
              Icon(p.statut.icone, color: p.statut.couleur, size: 20),
            ]),
          ),
        if (_alertes.length > visibles.length)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => widget.onAller(3),
              child: Text('+ ${_alertes.length - visibles.length} autres'),
            ),
          ),
      ],
    );
  }

  Widget _blocMouvements() {
    if (_mouvements.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text('Aucun mouvement pour le moment.',
            style: TextStyle(color: Colors.black54)),
      );
    }
    return Column(
      children: [
        for (final m in _mouvements)
          MouvementTile(mouvement: m, afficherProduit: true),
      ],
    );
  }
}
