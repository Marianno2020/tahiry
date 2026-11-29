import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../database/db_helper.dart';
import '../models/produit.dart';

/// Notifications locales (sans Internet) quand un produit passe en
/// stock faible ou en rupture.
///
/// Écrit pour flutter_local_notifications 19.x (paramètres positionnels).
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _pret = false;

  Future<void> init() async {
    const android = AndroidInitializationSettings('ic_notification');
    await _plugin.initialize(const InitializationSettings(android: android));

    // Android 13+ : demande l'autorisation d'afficher des notifications.
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    _pret = true;
  }

  /// Affiche l'alerte d'un produit. L'identifiant de la notification est celui
  /// du produit : une nouvelle alerte remplace l'ancienne au lieu de s'empiler.
  Future<void> alerteStock(Produit p) async {
    if (!_pret || p.id == null) return;

    final rupture = p.statut == StatutStock.rupture;
    final titre = rupture ? 'Rupture de stock' : 'Stock faible';
    final texte = rupture
        ? '${p.nom} est épuisé.'
        : '${p.nom} : il reste ${p.quantite} u. (seuil ${p.seuilAlerte}).';

    await _plugin.show(
      p.id!,
      titre,
      texte,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'alertes_stock',
          'Alertes de stock',
          channelDescription: 'Produits en stock faible ou en rupture',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }

  /// À appeler après une sortie ou une vente : notifie seulement si le statut
  /// du produit s'est aggravé (disponible → faible → rupture), pour éviter de
  /// répéter la même alerte à chaque vente.
  Future<void> verifierApres(int produitId, Produit avant) async {
    final apres = await DbHelper.instance.obtenirProduit(produitId);
    if (apres == null) return;
    if (apres.statut.index > avant.statut.index) {
      await alerteStock(apres);
    }
  }
}
