import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../database/db_helper.dart';
import '../models/ligne_vente.dart';
import '../models/produit.dart';
import '../services/notification_service.dart';
import '../widgets/tahiry_widgets.dart';
import 'liste_ventes_page.dart';

/// Nouvelle vente : on choisit les produits avec les boutons + / -,
/// puis on valide. Le stock est mis à jour automatiquement.
class VentesPage extends StatefulWidget {
  const VentesPage({super.key});

  @override
  State<VentesPage> createState() => _VentesPageState();
}

class _VentesPageState extends State<VentesPage> {
  final _db = DbHelper.instance;
  final _recherche = TextEditingController();

  List<Produit> _produits = [];
  final Map<int, Produit> _connus = {}; // pour calculer le total du panier
  final Map<int, int> _panier = {}; // produitId -> quantité
  bool _charge = false;
  bool _enCours = false;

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
      for (final p in liste) {
        _connus[p.id!] = p;
      }
      _charge = true;
    });
  }

  int get _total => _panier.entries
      .fold(0, (s, e) => s + e.value * _connus[e.key]!.prixVente);

  int get _nbArticles => _panier.values.fold(0, (s, q) => s + q);

  void _message(String texte) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texte)));
  }

  void _changer(Produit p, int delta) {
    final nouveau = (_panier[p.id!] ?? 0) + delta;
    if (nouveau < 0) return;
    if (nouveau > p.quantite) {
      _message('Stock disponible : ${p.quantite} u.');
      return;
    }
    setState(() {
      if (nouveau == 0) {
        _panier.remove(p.id!);
      } else {
        _panier[p.id!] = nouveau;
      }
    });
  }

  Future<void> _valider() async {
    if (_panier.isEmpty || _enCours) return;
    setState(() => _enCours = true);

    final ids = _panier.keys.toList();
    final total = _total;
    final lignes = _panier.entries
        .map((e) => LigneVente(
              produitId: e.key,
              quantite: e.value,
              prixUnitaire: _connus[e.key]!.prixVente,
            ))
        .toList();

    // Statut de chaque produit avant la vente, pour ne notifier que si ça empire.
    final avant = {for (final id in ids) id: _connus[id]!};

    try {
      final venteId = await _db.creerVente(lignes);
      setState(() => _panier.clear());
      await _charger();

      // Produits dont le stock est maintenant faible ou épuisé.
      final alertes = <String>[];
      for (final id in ids) {
        final p = await _db.obtenirProduit(id);
        if (p != null && p.enAlerte) {
          alertes.add('${p.nom} (${p.quantite} u.)');
          if (p.statut.index > avant[id]!.statut.index) {
            await NotificationService.instance.alerteStock(p);
          }
        }
      }
      _message([
        'Vente ${numeroVente(venteId)} enregistrée : ${ariary(total)}',
        if (alertes.isNotEmpty) 'Stock faible : ${alertes.join(', ')}',
      ].join('\n'));
    } on StockInsuffisantException catch (e) {
      _message(e.toString());
      await _charger();
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const TahiryHeader(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
          child: Row(children: [
            const Icon(Icons.shopping_cart, color: kBleu),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('Nouvelle vente',
                  style: TextStyle(
                      color: kBleu, fontSize: 20, fontWeight: FontWeight.w800)),
            ),
            if (_panier.isNotEmpty)
              TextButton(
                onPressed: () => setState(() => _panier.clear()),
                child: const Text('Vider'),
              ),
            IconButton(
              tooltip: 'Ventes enregistrées',
              icon: const Icon(Icons.receipt_long, color: kBleu),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ListeVentesPage()),
              ),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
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
        Expanded(child: _liste()),
        _barreTotal(),
      ],
    );
  }

  Widget _liste() {
    if (!_charge) return const Center(child: CircularProgressIndicator());
    if (_produits.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            'Aucun produit.\nAjoutez des produits dans l’onglet Produits.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54),
          ),
        ),
      );
    }
    return ListView.separated(
      itemCount: _produits.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) => _ligne(_produits[i]),
    );
  }

  Widget _ligne(Produit p) {
    final qte = _panier[p.id!] ?? 0;
    final rupture = p.quantite <= 0;

    return Container(
      color: qte > 0 ? kBleuClair.withValues(alpha: 0.6) : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(children: [
        Opacity(
          opacity: rupture ? 0.4 : 1,
          child: ProduitImage(chemin: p.imagePath, taille: 52),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.nom,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: rupture ? Colors.black45 : null)),
              Text(ariary(p.prixVente),
                  style: const TextStyle(
                      color: kBleu, fontWeight: FontWeight.w700)),
              Text(
                rupture ? 'Rupture de stock' : 'Stock : ${p.quantite} u.',
                style: TextStyle(
                    fontSize: 12,
                    color: rupture ? kRouge : Colors.black54),
              ),
            ],
          ),
        ),
        if (rupture)
          const Icon(Icons.cancel, color: kRouge)
        else if (qte == 0)
          IconButton.filledTonal(
            onPressed: () => _changer(p, 1),
            icon: const Icon(Icons.add),
          )
        else
          Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton.outlined(
              onPressed: () => _changer(p, -1),
              icon: const Icon(Icons.remove),
            ),
            SizedBox(
              width: 34,
              child: Text('$qte',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800)),
            ),
            IconButton.filled(
              onPressed: () => _changer(p, 1),
              icon: const Icon(Icons.add),
            ),
          ]),
      ]),
    );
  }

  Widget _barreTotal() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)],
      ),
      child: Row(children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _nbArticles == 0
                    ? 'Panier vide'
                    : '$_nbArticles article${_nbArticles > 1 ? 's' : ''}',
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
              Text(ariary(_total),
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: kBleu)),
            ],
          ),
        ),
        FilledButton.icon(
          onPressed: _panier.isEmpty || _enCours ? null : _valider,
          icon: const Icon(Icons.check),
          label: const Text('Valider la vente'),
        ),
      ]),
    );
  }
}
