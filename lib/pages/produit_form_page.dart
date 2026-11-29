import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as chemin;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../core/theme.dart';
import '../database/db_helper.dart';
import '../models/produit.dart';
import '../widgets/tahiry_widgets.dart';

/// Formulaire d'ajout (produit == null) ou de modification d'un produit.
class ProduitFormPage extends StatefulWidget {
  final Produit? produit;
  const ProduitFormPage({super.key, this.produit});

  @override
  State<ProduitFormPage> createState() => _ProduitFormPageState();
}

class _ProduitFormPageState extends State<ProduitFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _db = DbHelper.instance;

  final _reference = TextEditingController();
  final _nom = TextEditingController();
  final _description = TextEditingController();
  final _prixAchat = TextEditingController();
  final _prixVente = TextEditingController();
  final _quantite = TextEditingController(text: '0');
  final _seuil = TextEditingController(text: '5');

  String _categorie = categoriesProduit.first;
  String? _imagePath;

  bool get _edition => widget.produit != null;

  @override
  void initState() {
    super.initState();
    final p = widget.produit;
    if (p != null) {
      _reference.text = p.reference;
      _nom.text = p.nom;
      _description.text = p.description ?? '';
      _prixAchat.text = p.prixAchat.toString();
      _prixVente.text = p.prixVente.toString();
      _quantite.text = p.quantite.toString();
      _seuil.text = p.seuilAlerte.toString();
      _categorie = categoriesProduit.contains(p.categorie)
          ? p.categorie
          : categoriesProduit.last;
      _imagePath = p.imagePath;
    } else {
      _db.prochaineReference().then((r) {
        if (mounted && _reference.text.isEmpty) _reference.text = r;
      });
    }
  }

  @override
  void dispose() {
    for (final c in [
      _reference,
      _nom,
      _description,
      _prixAchat,
      _prixVente,
      _quantite,
      _seuil
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _choisirImage() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.photo_camera),
            title: const Text('Prendre une photo'),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library),
            title: const Text('Choisir dans la galerie'),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
        ]),
      ),
    );
    if (source == null) return;

    final photo = await ImagePicker()
        .pickImage(source: source, maxWidth: 1024, imageQuality: 80);
    if (photo == null) return;

    // On copie l'image dans le dossier de l'application pour qu'elle reste
    // disponible après redémarrage.
    final dossier = await getApplicationDocumentsDirectory();
    final dest = chemin.join(dossier.path,
        'produit_${DateTime.now().millisecondsSinceEpoch}${chemin.extension(photo.path)}');
    await File(photo.path).copy(dest);
    if (mounted) setState(() => _imagePath = dest);
  }

  void _message(String texte) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texte)));
  }

  Future<void> _enregistrer() async {
    if (!_formKey.currentState!.validate()) return;

    final desc = _description.text.trim();
    final produit = Produit(
      id: widget.produit?.id,
      reference: _reference.text.trim(),
      nom: _nom.text.trim(),
      categorie: _categorie,
      description: desc.isEmpty ? null : desc,
      imagePath: _imagePath,
      prixAchat: int.parse(_prixAchat.text),
      prixVente: int.parse(_prixVente.text),
      quantite: int.parse(_quantite.text),
      seuilAlerte: int.parse(_seuil.text),
    );

    try {
      if (_edition) {
        await _db.modifierProduit(produit);
      } else {
        await _db.ajouterProduit(produit);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        _message('Cette référence existe déjà.');
      } else {
        rethrow;
      }
    }
  }

  String? _obligatoire(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Champ obligatoire' : null;

  String? _entier(String? v) {
    if (v == null || v.trim().isEmpty) return 'Obligatoire';
    return int.tryParse(v) == null ? 'Nombre invalide' : null;
  }

  Widget _etiquette(String texte, {bool requis = false}) {
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Text.rich(TextSpan(
        text: texte,
        style: const TextStyle(color: kBleu, fontWeight: FontWeight.w700),
        children: [
          if (requis)
            const TextSpan(text: ' *', style: TextStyle(color: kRouge)),
        ],
      )),
    );
  }

  Widget _champNombre(TextEditingController c, {bool actif = true}) {
    return TextFormField(
      controller: c,
      enabled: actif,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      validator: _entier,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kBleu,
        foregroundColor: Colors.white,
        title: Text(_edition ? 'Modifier le produit' : 'Ajouter un produit'),
        actions: [
          IconButton(
              onPressed: _enregistrer, icon: const Icon(Icons.save_outlined)),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                InkWell(
                  onTap: _choisirImage,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: kBleuClair,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.photo_camera, color: kBleu, size: 40),
                        SizedBox(height: 6),
                        Text('Choisir\nune image',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: kBleu, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    children: [
                      const Text('Aperçu',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      ProduitImage(chemin: _imagePath, taille: 96),
                    ],
                  ),
                ),
              ],
            ),
            _etiquette('Référence', requis: true),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _reference,
                  validator: _obligatoire,
                  textCapitalization: TextCapitalization.characters,
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Scanner un code-barres (bientôt)',
                onPressed: () =>
                    _message('Le scan de code-barres sera ajouté plus tard.'),
                icon: const Icon(Icons.qr_code_scanner),
              ),
            ]),
            _etiquette('Nom du produit', requis: true),
            TextFormField(
              controller: _nom,
              validator: _obligatoire,
              textCapitalization: TextCapitalization.sentences,
            ),
            _etiquette('Catégorie', requis: true),
            DropdownButtonFormField<String>(
              // ignore: deprecated_member_use
              value: _categorie,
              items: [
                for (final c in categoriesProduit)
                  DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (v) => setState(() => _categorie = v ?? _categorie),
            ),
            _etiquette('Description'),
            TextFormField(
              controller: _description,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _etiquette('Prix d’achat (Ar)', requis: true),
                      _champNombre(_prixAchat),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _etiquette('Prix de vente (Ar)', requis: true),
                      _champNombre(_prixVente),
                    ],
                  ),
                ),
              ],
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _etiquette('Quantité en stock', requis: true),
                      _champNombre(_quantite, actif: !_edition),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _etiquette('Seuil d’alerte', requis: true),
                      _champNombre(_seuil),
                    ],
                  ),
                ),
              ],
            ),
            if (_edition)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'La quantité se modifie par une entrée ou une sortie de stock.',
                  style: TextStyle(color: Colors.black54, fontSize: 12),
                ),
              ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: kBleuClair,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(children: [
                Icon(Icons.info, color: kBleu),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Le produit sera enregistré dans votre base de données locale.',
                    style: TextStyle(color: kBleu),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                  label: const Text('Annuler'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _enregistrer,
                  icon: const Icon(Icons.check),
                  label: const Text('Enregistrer'),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
