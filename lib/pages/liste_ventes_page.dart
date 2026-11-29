import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../database/db_helper.dart';

/// Ventes enregistrées, de la plus récente à la plus ancienne.
class ListeVentesPage extends StatelessWidget {
  const ListeVentesPage({super.key});

  Future<void> _detail(BuildContext context, Map<String, Object?> vente) async {
    final id = vente['id'] as int;
    final lignes = await DbHelper.instance.lignesVente(id);
    if (!context.mounted) return;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Vente ${numeroVente(id)}',
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: kBleu)),
              Text(
                  '${dateFr(vente['date'] as String)} à ${heureFr(vente['date'] as String)}',
                  style: const TextStyle(color: Colors.black54)),
              const Divider(height: 24),
              for (final l in lignes)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    Expanded(
                      child: Text(
                          '${l['quantite']} × ${l['nom']}  (${ariary(l['prix_unitaire'] as int)})'),
                    ),
                    Text(
                        ariary((l['quantite'] as int) *
                            (l['prix_unitaire'] as int)),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ]),
                ),
              const Divider(height: 24),
              Row(children: [
                const Expanded(
                  child: Text('Total',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800)),
                ),
                Text(ariary(vente['total'] as int),
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: kBleu)),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kBleu,
        foregroundColor: Colors.white,
        title: const Text('Ventes enregistrées'),
      ),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: DbHelper.instance.listerVentes(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final ventes = snap.data!;
          if (ventes.isEmpty) {
            return const Center(
              child: Text('Aucune vente pour le moment.',
                  style: TextStyle(color: Colors.black54)),
            );
          }
          return ListView.separated(
            itemCount: ventes.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final v = ventes[i];
              return ListTile(
                leading: const Icon(Icons.shopping_cart, color: kBleu),
                title: Text('Vente ${numeroVente(v['id'] as int)}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                    '${dateFr(v['date'] as String)} • ${heureFr(v['date'] as String)}'),
                trailing: Text(ariary(v['total'] as int),
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 15)),
                onTap: () => _detail(context, v),
              );
            },
          );
        },
      ),
    );
  }
}
