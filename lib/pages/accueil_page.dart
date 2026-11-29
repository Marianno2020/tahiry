import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../database/db_helper.dart';
import '../models/produit.dart';
import '../models/statistiques.dart';
import '../widgets/tahiry_widgets.dart';
import 'produit_detail_page.dart';
import 'produit_form_page.dart';

/// Tableau de bord : ventes du jour, valeur du stock, produits en alerte
/// et derniers mouvements.
class AccueilPage extends StatefulWidget {
  /// Permet de changer d'onglet : 1 = Produits, 2 = Ventes, 4 = Historique.
  final void Function(int index) onAller;
  const AccueilPage({super.key, required this.onAller});

  @override
  State<AccueilPage> createState() => _AccueilPageState();
}

class _AccueilPageState extends State<AccueilPage> {
  final _db = DbHelper.instance;

  Statistiques? _stats;
  List<Produit> _alertes = [];
  List<Map<String, Object?>> _mouvements = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    final stats = await _db.statistiques();
    final alertes = await _db.produitsEnAlerte();
    final mouvements = await _db.historique(limite: 4);
    if (!mounted) return;
    setState(() {
      _stats = stats;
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
                      const Text('Tableau de bord',
                          style: TextStyle(
                              color: kBleu,
                              fontSize: 22,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 12),
                      Row(children: [
                        _carte(
                          Icons.payments,
                          'Ventes du jour',
                          ariary(s.ventesDuJour),
                          kVert,
                          sousTitre:
                              '${s.nbVentesDuJour} vente${s.nbVentesDuJour > 1 ? 's' : ''}',
                          onTap: () => widget.onAller(2),
                        ),
                        const SizedBox(width: 12),
                        _carte(
                          Icons.inventory_2,
                          'Produits',
                          '${s.nbProduits}',
                          kBleu,
                          onTap: () => widget.onAller(1),
                        ),
                      ]),
                      const SizedBox(height: 12),
                      Row(children: [
                        _carte(
                          Icons.account_balance_wallet,
                          'Valeur du stock (achat)',
                          ariary(s.valeurStock),
                          const Color(0xFF6A1B9A),
                        ),
                        const SizedBox(width: 12),
                        _carte(
                          Icons.warning_amber_rounded,
                          'Produits en alerte',
                          '${s.nbAlertes}',
                          s.nbAlertes > 0 ? kRouge : kVert,
                        ),
                      ]),
                      const SizedBox(height: 16),
                      Row(children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => widget.onAller(2),
                            icon: const Icon(Icons.shopping_cart),
                            label: const Text('Nouvelle vente'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _ajouterProduit,
                            icon: const Icon(Icons.add),
                            label: const Text('Ajouter un produit'),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 20),
                      _titre('Stock faible ou épuisé'),
                      _blocAlertes(),
                      const SizedBox(height: 20),
                      _titre('Derniers mouvements',
                          action: 'Voir tout >',
                          onAction: () => widget.onAller(4)),
                      _blocMouvements(),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget _carte(IconData icone, String libelle, String valeur, Color couleur,
      {String? sousTitre, VoidCallback? onTap}) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: couleur.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icone, color: couleur, size: 28),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(valeur,
                    style: TextStyle(
                        color: couleur,
                        fontSize: 22,
                        fontWeight: FontWeight.w800)),
              ),
              const SizedBox(height: 2),
              Text(libelle,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600)),
              if (sousTitre != null)
                Text(sousTitre,
                    style:
                        const TextStyle(fontSize: 12, color: Colors.black54)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _titre(String texte, {String? action, VoidCallback? onAction}) {
    return Row(children: [
      Expanded(
        child: Text(texte,
            style: const TextStyle(
                color: kBleu, fontSize: 16, fontWeight: FontWeight.w800)),
      ),
      if (action != null)
        TextButton(onPressed: onAction, child: Text(action)),
    ]);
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
              onPressed: () => widget.onAller(1),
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
