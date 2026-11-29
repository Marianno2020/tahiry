import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../database/db_helper.dart';
import '../models/produit.dart';
import '../services/notification_service.dart';
import '../widgets/tahiry_widgets.dart';
import 'historique_page.dart';
import 'produit_form_page.dart';

class ProduitDetailPage extends StatefulWidget {
  final int produitId;
  const ProduitDetailPage({super.key, required this.produitId});

  @override
  State<ProduitDetailPage> createState() => _ProduitDetailPageState();
}

class _ProduitDetailPageState extends State<ProduitDetailPage> {
  final _db = DbHelper.instance;
  Produit? _produit;
  List<Map<String, Object?>> _historique = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    final p = await _db.obtenirProduit(widget.produitId);
    final h = await _db.historique(produitId: widget.produitId, limite: 3);
    if (!mounted) return;
    setState(() {
      _produit = p;
      _historique = h;
    });
  }

  void _message(String texte) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texte)));
  }

  Future<void> _mouvement(String type) async {
    final quantite = TextEditingController();
    final note = TextEditingController();
    final entree = type == 'entree';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(entree ? 'Entrée de stock' : 'Sortie de stock'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: quantite,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Quantité'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: note,
            decoration: InputDecoration(
              labelText: 'Motif (facultatif)',
              hintText: entree ? 'Réapprovisionnement' : 'Perte / Ajustement',
            ),
          ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Valider')),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await _db.enregistrerMouvement(
        produitId: widget.produitId,
        type: type,
        quantite: int.tryParse(quantite.text) ?? 0,
        note: note.text.trim().isEmpty ? null : note.text.trim(),
      );
      final avant = _produit;
      if (type == 'sortie' && avant != null) {
        await NotificationService.instance
            .verifierApres(widget.produitId, avant);
      }
      _charger();
    } on StockInsuffisantException catch (e) {
      _message(e.toString());
    } on ArgumentError catch (e) {
      _message('${e.message}');
    }
  }

  Future<void> _modifier() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProduitFormPage(produit: _produit)),
    );
    _charger();
  }

  Future<void> _supprimer() async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer ce produit ?'),
        content: Text(
            '« ${_produit!.nom} » et son historique de stock seront supprimés.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: kRouge),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Supprimer')),
        ],
      ),
    );
    if (confirme != true) return;

    try {
      await _db.supprimerProduit(widget.produitId);
      if (!mounted) return;
      Navigator.pop(context);
    } on ProduitUtiliseException catch (e) {
      _message(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _produit;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kBleu,
        foregroundColor: Colors.white,
        title: const Text('Détails du produit'),
        actions: [
          PopupMenuButton<String>(
            onSelected: _mouvement,
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'entree', child: Text('Entrée de stock')),
              PopupMenuItem(value: 'sortie', child: Text('Sortie de stock')),
            ],
          ),
        ],
      ),
      body: p == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(children: [
                  ProduitImage(chemin: p.imagePath, taille: 110),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.nom,
                            style: const TextStyle(
                                fontSize: 24, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text('Réf : ${p.reference}',
                            style: const TextStyle(color: Colors.black54)),
                        const SizedBox(height: 8),
                        CategorieChip(p.categorie),
                      ],
                    ),
                  ),
                ]),
                if (p.description != null) ...[
                  const SizedBox(height: 12),
                  Text(p.description!,
                      style: const TextStyle(color: Colors.black87)),
                ],
                const SizedBox(height: 16),
                _carteStock(p),
                const SizedBox(height: 12),
                _info(Icons.savings_outlined, 'Prix d’achat :',
                    ariary(p.prixAchat)),
                _info(Icons.sell_outlined, 'Prix de vente :',
                    ariary(p.prixVente)),
                _info(Icons.warning_amber_rounded, 'Seuil d’alerte :',
                    '${p.seuilAlerte} unités',
                    couleurIcone: kOrange),
                _info(Icons.calendar_month, 'Ajouté le :',
                    p.createdAt == null ? '-' : dateFr(p.createdAt!)),
                const SizedBox(height: 12),
                _carteHistorique(),
              ],
            ),
      bottomNavigationBar: p == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _modifier,
                      icon: const Icon(Icons.edit),
                      label: const Text('Modifier'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: kRouge),
                      onPressed: _supprimer,
                      icon: const Icon(Icons.delete),
                      label: const Text('Supprimer'),
                    ),
                  ),
                ]),
              ),
            ),
    );
  }

  Widget _carteStock(Produit p) {
    final statut = p.statut;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kBleuClair,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(children: [
        const Icon(Icons.inventory_2, color: kBleu, size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Stock actuel',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              Text('${p.quantite} u.',
                  style: const TextStyle(
                      color: kBleu, fontSize: 26, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        Container(width: 1, height: 44, color: Colors.black12),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Statut',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Row(children: [
                Icon(statut.icone, color: statut.couleur, size: 24),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(statut.libelle,
                      style: TextStyle(
                          color: statut.couleur,
                          fontWeight: FontWeight.w800,
                          fontSize: 15)),
                ),
              ]),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _info(IconData icone, String label, String valeur,
      {Color couleurIcone = kBleu}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      child: Row(children: [
        Icon(icone, color: couleurIcone),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 15))),
        Text(valeur,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
      ]),
    );
  }

  Widget _carteHistorique() {
    return Container(
      decoration: BoxDecoration(
        color: kBleuClair,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(children: [
            const Icon(Icons.bar_chart, color: kBleu),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('Historique récent',
                  style: TextStyle(
                      color: kBleu, fontSize: 16, fontWeight: FontWeight.w800)),
            ),
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) =>
                        HistoriquePage(produitId: widget.produitId)),
              ),
              child: const Text('Voir tout >'),
            ),
          ]),
        ),
        if (_historique.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Aucun mouvement pour le moment.',
                style: TextStyle(color: Colors.black54)),
          )
        else
          for (final m in _historique) MouvementTile(mouvement: m),
      ]),
    );
  }
}
