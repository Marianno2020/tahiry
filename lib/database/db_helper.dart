import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/ligne_vente.dart';
import '../models/produit.dart';
import '../models/statistiques.dart';

class StockInsuffisantException implements Exception {
  final String produit;
  final int disponible;
  StockInsuffisantException(this.produit, this.disponible);

  @override
  String toString() =>
      'Stock insuffisant pour $produit (disponible : $disponible)';
}

class ProduitUtiliseException implements Exception {
  @override
  String toString() =>
      'Ce produit a déjà été vendu : il ne peut pas être supprimé.';
}

class DbHelper {
  DbHelper._();
  static final DbHelper instance = DbHelper._();
  static Database? _db;
  static String? _cheminTest;

  /// Pour les tests : ferme la base courante et utilise [chemin]
  /// (ex. inMemoryDatabasePath) pour la prochaine ouverture.
  @visibleForTesting
  static Future<void> reinitialiser({String? chemin}) async {
    await _db?.close();
    _db = null;
    _cheminTest = chemin;
  }

  Future<Database> get database async => _db ??= await _ouvrir();

  Future<Database> _ouvrir() async {
    final chemin = _cheminTest ?? join(await getDatabasesPath(), 'tahiry.db');
    return openDatabase(
      chemin,
      version: 2,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) => _creerTables(db),
      // ATTENTION (développement uniquement) : la version 2 recrée toutes les
      // tables. À remplacer par de vraies migrations avant la publication.
      onUpgrade: (db, _, __) async {
        for (final t in ['lignes_vente', 'mouvements', 'ventes', 'produits']) {
          await db.execute('DROP TABLE IF EXISTS $t');
        }
        await _creerTables(db);
      },
    );
  }

  Future<void> _creerTables(Database db) async {
    await db.execute('''
      CREATE TABLE produits (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        reference TEXT NOT NULL UNIQUE,
        nom TEXT NOT NULL,
        categorie TEXT NOT NULL DEFAULT 'Autre',
        description TEXT,
        image_path TEXT,
        prix_achat INTEGER NOT NULL DEFAULT 0,
        prix_vente INTEGER NOT NULL,
        quantite INTEGER NOT NULL DEFAULT 0,
        seuil_alerte INTEGER NOT NULL DEFAULT 5,
        created_at TEXT NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE ventes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        total INTEGER NOT NULL DEFAULT 0
      )''');
    await db.execute('''
      CREATE TABLE lignes_vente (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        vente_id INTEGER NOT NULL REFERENCES ventes(id),
        produit_id INTEGER NOT NULL REFERENCES produits(id),
        quantite INTEGER NOT NULL,
        prix_unitaire INTEGER NOT NULL
      )''');
    // Journal de traçabilité : type = 'entree' | 'sortie' | 'vente'
    await db.execute('''
      CREATE TABLE mouvements (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        produit_id INTEGER NOT NULL REFERENCES produits(id),
        type TEXT NOT NULL,
        quantite INTEGER NOT NULL,
        date TEXT NOT NULL,
        vente_id INTEGER REFERENCES ventes(id),
        note TEXT
      )''');
  }

  String _maintenant() => DateTime.now().toIso8601String();

  // ---------- Produits ----------

  /// Propose la prochaine référence libre, ex. "PRD-006".
  Future<String> prochaineReference() async {
    final db = await database;
    final r = await db.rawQuery('SELECT COALESCE(MAX(id), 0) + 1 AS n FROM produits');
    final n = (r.first['n'] as int);
    return 'PRD-${n.toString().padLeft(3, '0')}';
  }

  Future<int> ajouterProduit(Produit p) async {
    final db = await database;
    return db.transaction((txn) async {
      // On insère à 0 puis on passe par une entrée pour tracer le stock initial.
      final id = await txn.insert('produits', {
        ...p.toMap(),
        'quantite': 0,
        'created_at': _maintenant(),
      });
      if (p.quantite > 0) {
        await _appliquerMouvement(txn,
            produitId: id,
            type: 'entree',
            quantite: p.quantite,
            note: 'Stock initial');
      }
      return id;
    });
  }

  /// Modifie les informations du produit. La quantité ne change que par
  /// des mouvements (entrée, sortie, vente) pour garder l'historique fiable.
  Future<void> modifierProduit(Produit p) async {
    final db = await database;
    await db.update(
      'produits',
      {
        'reference': p.reference,
        'nom': p.nom,
        'categorie': p.categorie,
        'description': p.description,
        'image_path': p.imagePath,
        'prix_achat': p.prixAchat,
        'prix_vente': p.prixVente,
        'seuil_alerte': p.seuilAlerte,
      },
      where: 'id = ?',
      whereArgs: [p.id],
    );
  }

  /// Supprime un produit jamais vendu (avec son historique d'entrées/sorties).
  Future<void> supprimerProduit(int id) async {
    final db = await database;
    await db.transaction((txn) async {
      final ventes = Sqflite.firstIntValue(await txn.rawQuery(
              'SELECT COUNT(*) FROM lignes_vente WHERE produit_id = ?', [id])) ??
          0;
      if (ventes > 0) throw ProduitUtiliseException();
      await txn.delete('mouvements', where: 'produit_id = ?', whereArgs: [id]);
      await txn.delete('produits', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<Produit?> obtenirProduit(int id) async {
    final db = await database;
    final rows = await db.query('produits', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Produit.fromMap(rows.first);
  }

  Future<List<Produit>> listerProduits({String? recherche}) async {
    final db = await database;
    final q = recherche?.trim() ?? '';
    final rows = await db.query(
      'produits',
      where: q.isEmpty ? null : 'nom LIKE ? OR reference LIKE ?',
      whereArgs: q.isEmpty ? null : ['%$q%', '%$q%'],
      orderBy: 'nom COLLATE NOCASE',
    );
    return rows.map(Produit.fromMap).toList();
  }

  Future<int> compterProduits() async {
    final db = await database;
    return Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM produits')) ??
        0;
  }

  Future<List<Produit>> produitsEnAlerte() async {
    final db = await database;
    final rows = await db.query('produits',
        where: 'quantite <= seuil_alerte', orderBy: 'quantite');
    return rows.map(Produit.fromMap).toList();
  }

  // ---------- Mouvements de stock ----------

  /// Enregistre une entrée ou une sortie manuelle. Retourne la nouvelle quantité.
  Future<int> enregistrerMouvement({
    required int produitId,
    required String type, // 'entree' ou 'sortie'
    required int quantite,
    String? note,
  }) async {
    final db = await database;
    return db.transaction((txn) => _appliquerMouvement(txn,
        produitId: produitId, type: type, quantite: quantite, note: note));
  }

  Future<int> _appliquerMouvement(
    Transaction txn, {
    required int produitId,
    required String type,
    required int quantite,
    int? venteId,
    String? note,
  }) async {
    if (quantite <= 0) throw ArgumentError('La quantité doit être positive');

    final rows = await txn.query('produits',
        columns: ['nom', 'quantite'],
        where: 'id = ?',
        whereArgs: [produitId]);
    if (rows.isEmpty) throw ArgumentError('Produit introuvable');

    final nom = rows.first['nom'] as String;
    final actuel = rows.first['quantite'] as int;
    final nouveau = type == 'entree' ? actuel + quantite : actuel - quantite;
    if (nouveau < 0) throw StockInsuffisantException(nom, actuel);

    await txn.update('produits', {'quantite': nouveau},
        where: 'id = ?', whereArgs: [produitId]);
    await txn.insert('mouvements', {
      'produit_id': produitId,
      'type': type,
      'quantite': quantite,
      'date': _maintenant(),
      'vente_id': venteId,
      'note': note,
    });
    return nouveau;
  }

  /// Historique des mouvements (tous les produits, ou un seul), du plus récent
  /// au plus ancien.
  Future<List<Map<String, Object?>>> historique(
      {int? produitId, int? limite}) async {
    final db = await database;
    return db.rawQuery('''
      SELECT m.*, p.nom AS produit_nom
      FROM mouvements m
      JOIN produits p ON p.id = m.produit_id
      ${produitId != null ? 'WHERE m.produit_id = ?' : ''}
      ORDER BY m.date DESC, m.id DESC
      ${limite != null ? 'LIMIT $limite' : ''}
    ''', produitId != null ? [produitId] : null);
  }

  // ---------- Ventes ----------

  /// Crée une vente et met le stock à jour. Tout est annulé si un produit
  /// n'a pas assez de stock. Retourne l'id de la vente.
  Future<int> creerVente(List<LigneVente> lignes) async {
    if (lignes.isEmpty) throw ArgumentError('La vente est vide');
    final db = await database;
    return db.transaction((txn) async {
      final venteId =
          await txn.insert('ventes', {'date': _maintenant(), 'total': 0});
      var total = 0;
      for (final l in lignes) {
        await _appliquerMouvement(txn,
            produitId: l.produitId,
            type: 'vente',
            quantite: l.quantite,
            venteId: venteId);
        await txn.insert('lignes_vente', {
          'vente_id': venteId,
          'produit_id': l.produitId,
          'quantite': l.quantite,
          'prix_unitaire': l.prixUnitaire,
        });
        total += l.quantite * l.prixUnitaire;
      }
      await txn.update('ventes', {'total': total},
          where: 'id = ?', whereArgs: [venteId]);
      return venteId;
    });
  }

  /// Liste des ventes, de la plus récente à la plus ancienne.
  Future<List<Map<String, Object?>>> listerVentes({int? limite}) async {
    final db = await database;
    return db.query('ventes', orderBy: 'date DESC, id DESC', limit: limite);
  }

  /// Détail d'une vente : produit, quantité, prix unitaire.
  Future<List<Map<String, Object?>>> lignesVente(int venteId) async {
    final db = await database;
    return db.rawQuery('''
      SELECT l.quantite, l.prix_unitaire, p.nom
      FROM lignes_vente l
      JOIN produits p ON p.id = l.produit_id
      WHERE l.vente_id = ?
    ''', [venteId]);
  }

  // ---------- Tableau de bord ----------

  Future<Statistiques> statistiques() async {
    final db = await database;

    final produits = await db.rawQuery('''
      SELECT COUNT(*) AS n,
             COALESCE(SUM(quantite * prix_achat), 0) AS valeur,
             COALESCE(SUM(CASE WHEN quantite <= seuil_alerte THEN 1 ELSE 0 END), 0) AS alertes
      FROM produits
    ''');

    final jour = DateTime.now().toIso8601String().substring(0, 10);
    final ventes = await db.rawQuery(
      'SELECT COALESCE(SUM(total), 0) AS total, COUNT(*) AS n FROM ventes WHERE date LIKE ?',
      ['$jour%'],
    );

    final hier = DateTime.now()
        .subtract(const Duration(days: 1))
        .toIso8601String()
        .substring(0, 10);
    final ventesHier = await db.rawQuery(
      'SELECT COALESCE(SUM(total), 0) AS total FROM ventes WHERE date LIKE ?',
      ['$hier%'],
    );

    return Statistiques(
      ventesHier: ventesHier.first['total'] as int,
      nbProduits: produits.first['n'] as int,
      valeurStock: produits.first['valeur'] as int,
      nbAlertes: produits.first['alertes'] as int,
      ventesDuJour: ventes.first['total'] as int,
      nbVentesDuJour: ventes.first['n'] as int,
    );
  }

  /// Total des ventes de chacun des 7 derniers jours (du plus ancien à aujourd'hui).
  Future<List<int>> ventesSemaine() async {
    final db = await database;
    final auj = DateTime.now();
    final debut =
        DateTime(auj.year, auj.month, auj.day).subtract(const Duration(days: 6));
    final rows = await db.rawQuery('''
      SELECT substr(date, 1, 10) AS jour, SUM(total) AS total
      FROM ventes
      WHERE date >= ?
      GROUP BY jour
    ''', [debut.toIso8601String()]);
    final parJour = {
      for (final r in rows) r['jour'] as String: r['total'] as int
    };
    return List.generate(7, (i) {
      final d = debut.add(Duration(days: i));
      return parJour[d.toIso8601String().substring(0, 10)] ?? 0;
    });
  }
}
