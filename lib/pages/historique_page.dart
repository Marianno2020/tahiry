import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../database/db_helper.dart';
import '../widgets/tahiry_widgets.dart';

/// Historique des mouvements : de tous les produits, ou d'un seul si
/// [produitId] est fourni.
class HistoriquePage extends StatelessWidget {
  final int? produitId;
  const HistoriquePage({super.key, this.produitId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kBleu,
        foregroundColor: Colors.white,
        title: const Text('Historique'),
      ),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: DbHelper.instance.historique(produitId: produitId),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final mouvements = snap.data!;
          if (mouvements.isEmpty) {
            return const Center(
              child: Text('Aucun mouvement enregistré.',
                  style: TextStyle(color: Colors.black54)),
            );
          }
          return ListView.separated(
            itemCount: mouvements.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) => MouvementTile(
              mouvement: mouvements[i],
              afficherProduit: produitId == null,
            ),
          );
        },
      ),
    );
  }
}
