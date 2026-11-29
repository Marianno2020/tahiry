import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../database/db_helper.dart';
import '../models/produit.dart';
import '../widgets/tahiry_widgets.dart';
import 'produit_detail_page.dart';
import 'produit_form_page.dart';

class ProduitsPage extends StatefulWidget {
  const ProduitsPage({super.key});

  @override
  State<ProduitsPage> createState() => _ProduitsPageState();
}

class _ProduitsPageState extends State<ProduitsPage> {
  final _db = DbHelper.instance;
  final _recherche = TextEditingController();
  final _focus = FocusNode();

  List<Produit> _produits = [];
  int _total = 0;
  bool _charge = false;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _recherche.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    final liste = await _db.listerProduits(recherche: _recherche.text);
    final total = await _db.compterProduits();
    if (!mounted) return;
    setState(() {
      _produits = liste;
      _total = total;
      _charge = true;
    });
  }

  Future<void> _ajouter() async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => const ProduitFormPage()));
    _charger();
  }

  Future<void> _ouvrir(Produit p) async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => ProduitDetailPage(produitId: p.id!)));
    _charger();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: _ajouter,
        backgroundColor: kBleu,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          const TahiryHeader(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: _carteTitre(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: TextField(
              controller: _recherche,
              focusNode: _focus,
              onChanged: (_) => _charger(),
              decoration: InputDecoration(
                hintText: 'Rechercher un produit...',
                prefixIcon: const Icon(Icons.search, color: kBleu),
                filled: true,
                fillColor: kBleuClair,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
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
        ],
      ),
    );
  }

  Widget _carteTitre() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [Color(0xFF1565C0), Color(0xFF42A5F5)]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Icon(Icons.inventory_2, color: Colors.white, size: 34),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Mes Produits',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800)),
                Text('Total : $_total produit${_total > 1 ? 's' : ''}',
                    style: const TextStyle(color: Colors.white, fontSize: 13)),
              ],
            ),
          ),
          IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: kBleu),
            onPressed: () => _focus.requestFocus(),
            icon: const Icon(Icons.search, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _liste() {
    if (!_charge) return const Center(child: CircularProgressIndicator());
    if (_produits.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            _recherche.text.isEmpty
                ? 'Aucun produit pour le moment.\nAppuyez sur + pour en ajouter.'
                : 'Aucun produit ne correspond à la recherche.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54),
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 90),
      itemCount: _produits.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) => _ligne(_produits[i]),
    );
  }

  Widget _ligne(Produit p) {
    final statut = p.statut;
    return InkWell(
      onTap: () => _ouvrir(p),
      child: Container(
        color: statut == StatutStock.rupture ? kRoseRupture : null,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            ProduitImage(chemin: p.imagePath, taille: 60),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.nom,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                  Text('Réf : ${p.reference}',
                      style: const TextStyle(
                          color: Colors.black54, fontSize: 12)),
                  const SizedBox(height: 4),
                  CategorieChip(p.categorie),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${p.quantite} u.',
                        style: TextStyle(
                            color: statut.couleur,
                            fontWeight: FontWeight.w800,
                            fontSize: 16)),
                    const SizedBox(width: 4),
                    Icon(statut.icone, color: statut.couleur, size: 20),
                  ],
                ),
                const SizedBox(height: 4),
                Text(ariary(p.prixVente),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
            const Icon(Icons.chevron_right, color: kBleu),
          ],
        ),
      ),
    );
  }
}
