import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../database/db_helper.dart';
import '../models/produit.dart';
import '../services/notification_service.dart';
import '../widgets/tahiry_widgets.dart';

/// Entrées (réapprovisionnement) et sorties (perte, casse, ajustement) de stock.
class StockPage extends StatefulWidget {
  const StockPage({super.key});

  @override
  State<StockPage> createState() => _StockPageState();
}

class _StockPageState extends State<StockPage> {
  final _db = DbHelper.instance;
  final _recherche = TextEditingController();

  String _type = 'entree'; // 'entree' ou 'sortie'
  int _filtre = 0; // 0 = tous, 1 = stock faible, 2 = rupture
  List<Produit> _produits = [];
  bool _charge = false;

  bool get _entree => _type == 'entree';
  Color get _couleur => _entree ? kVert : kOrange;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _recherche.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    final liste = await _db.listerProduits(recherche: _recherche.text);
    if (!mounted) return;
    setState(() {
      _produits = liste;
      _charge = true;
    });
  }

  int _nb(StatutStock s) => _produits.where((p) => p.statut == s).length;

  List<Produit> get _visibles => switch (_filtre) {
        1 => _produits.where((p) => p.statut == StatutStock.faible).toList(),
        2 => _produits.where((p) => p.statut == StatutStock.rupture).toList(),
        _ => _produits,
      };

  void _message(String texte) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texte)));
  }

  Future<void> _ouvrir(Produit p) async {
    if (!_entree && p.quantite <= 0) {
      _message('Stock épuisé : aucune sortie possible pour ${p.nom}.');
      return;
    }

    final r = await showModalBottomSheet<({int quantite, String note})>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FeuilleMouvement(produit: p, type: _type),
    );
    if (r == null) return;

    try {
      final nouveau = await _db.enregistrerMouvement(
        produitId: p.id!,
        type: _type,
        quantite: r.quantite,
        note: r.note,
      );
      if (!_entree) {
        await NotificationService.instance.verifierApres(p.id!, p);
      }
      await _charger();
      _message(
          '${_entree ? 'Entrée' : 'Sortie'} enregistrée : ${p.nom} → $nouveau u.');
    } on StockInsuffisantException catch (e) {
      _message(e.toString());
    } on ArgumentError catch (e) {
      _message('${e.message}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const TahiryHeader(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(children: [
            const Icon(Icons.swap_horiz, color: kBleu),
            const SizedBox(width: 8),
            const Text('Mouvements de stock',
                style: TextStyle(
                    color: kBleu, fontSize: 20, fontWeight: FontWeight.w800)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                    value: 'entree',
                    icon: Icon(Icons.add_circle_outline),
                    label: Text('Entrée')),
                ButtonSegment(
                    value: 'sortie',
                    icon: Icon(Icons.remove_circle_outline),
                    label: Text('Sortie')),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: _couleur,
                selectedForegroundColor: Colors.white,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              _entree
                  ? 'Touchez un produit pour ajouter du stock.'
                  : 'Touchez un produit pour retirer du stock (perte, casse...).',
              style: const TextStyle(color: Colors.black54, fontSize: 12),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: TextField(
            controller: _recherche,
            onChanged: (_) => _charger(),
            decoration: InputDecoration(
              hintText: 'Rechercher un produit...',
              prefixIcon: const Icon(Icons.search, color: kBleu),
              filled: true,
              fillColor: kBleuClair,
              contentPadding: EdgeInsets.zero,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(children: [
            ChoiceChip(
              label: Text('Tous (${_produits.length})'),
              selected: _filtre == 0,
              onSelected: (_) => setState(() => _filtre = 0),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: Text('Stock faible (${_nb(StatutStock.faible)})'),
              selected: _filtre == 1,
              onSelected: (_) => setState(() => _filtre = 1),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: Text('Rupture (${_nb(StatutStock.rupture)})'),
              selected: _filtre == 2,
              onSelected: (_) => setState(() => _filtre = 2),
            ),
          ]),
        ),
        Expanded(child: _liste()),
      ],
    );
  }

  Widget _liste() {
    if (!_charge) return const Center(child: CircularProgressIndicator());
    final produits = _visibles;
    if (produits.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text('Aucun produit à afficher.',
              style: TextStyle(color: Colors.black54)),
        ),
      );
    }
    return ListView.separated(
      itemCount: produits.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final p = produits[i];
        final statut = p.statut;
        return ListTile(
          onTap: () => _ouvrir(p),
          leading: ProduitImage(chemin: p.imagePath, taille: 48),
          title: Text(p.nom,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('Réf : ${p.reference}'),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${p.quantite} u.',
                    style: TextStyle(
                        color: statut.couleur,
                        fontWeight: FontWeight.w800,
                        fontSize: 16)),
                Text(statut.libelle,
                    style: TextStyle(color: statut.couleur, fontSize: 11)),
              ],
            ),
            const SizedBox(width: 8),
            Icon(
              _entree ? Icons.add_circle : Icons.remove_circle,
              color: _couleur,
              size: 30,
            ),
          ]),
        );
      },
    );
  }
}

/// Feuille du bas : quantité (+ / -), motif, aperçu du nouveau stock.
class _FeuilleMouvement extends StatefulWidget {
  final Produit produit;
  final String type;
  const _FeuilleMouvement({required this.produit, required this.type});

  @override
  State<_FeuilleMouvement> createState() => _FeuilleMouvementState();
}

class _FeuilleMouvementState extends State<_FeuilleMouvement> {
  final _qte = TextEditingController(text: '1');
  late String _motif = _motifs.first;

  bool get _entree => widget.type == 'entree';
  Color get _couleur => _entree ? kVert : kOrange;

  List<String> get _motifs => _entree
      ? ['Réapprovisionnement', 'Retour client', 'Ajustement inventaire']
      : ['Perte', 'Casse / périmé', 'Ajustement inventaire', 'Usage personnel'];

  int get _valeur => int.tryParse(_qte.text) ?? 0;
  int get _stock => widget.produit.quantite;
  bool get _valide => _valeur > 0 && (_entree || _valeur <= _stock);
  int get _nouveauStock => _entree ? _stock + _valeur : _stock - _valeur;

  @override
  void dispose() {
    _qte.dispose();
    super.dispose();
  }

  void _changer(int delta) {
    final max = _entree ? 999999 : _stock;
    final v = (_valeur + delta).clamp(1, max).toInt();
    setState(() => _qte.text = '$v');
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.produit;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              ProduitImage(chemin: p.imagePath, taille: 56),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.nom,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800)),
                    Text('Stock actuel : $_stock u.',
                        style: const TextStyle(color: Colors.black54)),
                  ],
                ),
              ),
            ]),
            const SizedBox(height: 16),
            Text(_entree ? 'Quantité à ajouter' : 'Quantité à retirer',
                style: TextStyle(color: _couleur, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Row(children: [
              IconButton.outlined(
                onPressed: () => _changer(-1),
                icon: const Icon(Icons.remove),
              ),
              Expanded(
                child: TextField(
                  controller: _qte,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w800),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: _couleur),
                onPressed: () => _changer(1),
                icon: const Icon(Icons.add),
              ),
            ]),
            const SizedBox(height: 8),
            if (!_entree && _valeur > _stock)
              const Text('La quantité dépasse le stock disponible.',
                  style: TextStyle(color: kRouge))
            else if (_valeur > 0)
              Text('Nouveau stock : $_nouveauStock u.',
                  style: TextStyle(
                      color: _couleur, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            const Text('Motif',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final m in _motifs)
                  ChoiceChip(
                    label: Text(m),
                    selected: _motif == m,
                    onSelected: (_) => setState(() => _motif = m),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: _couleur),
                onPressed: _valide
                    ? () => Navigator.pop(
                        context, (quantite: _valeur, note: _motif))
                    : null,
                icon: const Icon(Icons.check),
                label: Text(_entree
                    ? 'Valider l’entrée'
                    : 'Valider la sortie'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
