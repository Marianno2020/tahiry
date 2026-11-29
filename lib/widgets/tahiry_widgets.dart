import 'dart:io';

import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/produit.dart';

/// En-tête bleu "TAHIRY" avec l'indicateur Hors ligne.
class TahiryHeader extends StatelessWidget {
  const TahiryHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
          16, MediaQuery.of(context).padding.top + 12, 16, 16),
      decoration: const BoxDecoration(
        color: kBleu,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.inventory_2, color: kBleu, size: 28),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('TAHIRY',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1)),
                Text('Gestion de stock & ventes',
                    style: TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off, color: Colors.white, size: 22),
              SizedBox(height: 2),
              Text('Hors ligne',
                  style: TextStyle(color: Colors.white70, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Photo du produit, ou une icône si aucune image n'est enregistrée.
class ProduitImage extends StatelessWidget {
  final String? chemin;
  final double taille;
  const ProduitImage({super.key, this.chemin, this.taille = 56});

  @override
  Widget build(BuildContext context) {
    final existe = chemin != null && File(chemin!).existsSync();
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: existe
          ? Image.file(File(chemin!),
              width: taille, height: taille, fit: BoxFit.cover)
          : Container(
              width: taille,
              height: taille,
              color: kBleuClair,
              child: Icon(Icons.inventory_2_outlined,
                  color: kBleu, size: taille * 0.5),
            ),
    );
  }
}

/// Petite pastille de catégorie (Alimentation, Boisson, ...).
class CategorieChip extends StatelessWidget {
  final String categorie;
  const CategorieChip(this.categorie, {super.key});

  Color get _couleur => switch (categorie) {
        'Alimentation' => const Color(0xFF1976D2),
        'Boisson' => const Color(0xFF2E7D32),
        'Entretien' => const Color(0xFF7B1FA2),
        'Hygiène' => const Color(0xFF00838F),
        _ => const Color(0xFF616161),
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: _couleur.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(categorie,
          style: TextStyle(
              color: _couleur, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

/// Libellé, couleur et icône selon le statut du stock.
extension StatutUi on StatutStock {
  String get libelle => switch (this) {
        StatutStock.disponible => 'Disponible',
        StatutStock.faible => 'Stock faible',
        StatutStock.rupture => 'Rupture',
      };

  Color get couleur => switch (this) {
        StatutStock.disponible => kVert,
        StatutStock.faible => kOrange,
        StatutStock.rupture => kRouge,
      };

  IconData get icone => switch (this) {
        StatutStock.disponible => Icons.check_circle,
        StatutStock.faible => Icons.error,
        StatutStock.rupture => Icons.cancel,
      };
}

/// Une ligne de l'historique des mouvements.
class MouvementTile extends StatelessWidget {
  final Map<String, Object?> mouvement;
  final bool afficherProduit;
  const MouvementTile(
      {super.key, required this.mouvement, this.afficherProduit = false});

  @override
  Widget build(BuildContext context) {
    final type = mouvement['type'] as String;
    final quantite = mouvement['quantite'] as int;
    final venteId = mouvement['vente_id'] as int?;
    final note = mouvement['note'] as String?;

    final (icone, couleur, titre) = switch (type) {
      'entree' => (Icons.add_circle, kVert, 'Entrée de stock'),
      'sortie' => (Icons.remove_circle, kOrange, 'Sortie de stock'),
      _ => (Icons.shopping_cart, kBleu, 'Vente'),
    };

    final detail = venteId != null
        ? 'Vente #V${venteId.toString().padLeft(4, '0')}'
        : (note ?? '');
    final sousTitre = [
      dateFr(mouvement['date'] as String),
      if (afficherProduit) mouvement['produit_nom'] as String,
      if (detail.isNotEmpty) detail,
    ].join(' • ');

    return ListTile(
      dense: true,
      leading: Icon(icone, color: couleur, size: 30),
      title: Text(titre, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(sousTitre),
      trailing: Text(
        '${type == 'entree' ? '+' : '-'}$quantite u.',
        style: TextStyle(
          color: type == 'entree' ? kVert : kRouge,
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
      ),
    );
  }
}
