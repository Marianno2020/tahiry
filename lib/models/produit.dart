enum StatutStock { disponible, faible, rupture }

const categoriesProduit = [
  'Alimentation',
  'Boisson',
  'Entretien',
  'Hygiène',
  'Autre',
];

class Produit {
  final int? id;
  final String reference;
  final String nom;
  final String categorie;
  final String? description;
  final String? imagePath;
  final int prixAchat; // en Ariary (entier, pas de décimales)
  final int prixVente;
  final int quantite;
  final int seuilAlerte;
  final String? createdAt;

  const Produit({
    this.id,
    required this.reference,
    required this.nom,
    this.categorie = 'Autre',
    this.description,
    this.imagePath,
    this.prixAchat = 0,
    required this.prixVente,
    this.quantite = 0,
    this.seuilAlerte = 5,
    this.createdAt,
  });

  StatutStock get statut {
    if (quantite <= 0) return StatutStock.rupture;
    if (quantite <= seuilAlerte) return StatutStock.faible;
    return StatutStock.disponible;
  }

  /// Vrai quand le stock a atteint le seuil critique (ou est épuisé).
  bool get enAlerte => statut != StatutStock.disponible;

  factory Produit.fromMap(Map<String, Object?> m) => Produit(
        id: m['id'] as int,
        reference: m['reference'] as String,
        nom: m['nom'] as String,
        categorie: m['categorie'] as String,
        description: m['description'] as String?,
        imagePath: m['image_path'] as String?,
        prixAchat: m['prix_achat'] as int,
        prixVente: m['prix_vente'] as int,
        quantite: m['quantite'] as int,
        seuilAlerte: m['seuil_alerte'] as int,
        createdAt: m['created_at'] as String?,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'reference': reference,
        'nom': nom,
        'categorie': categorie,
        'description': description,
        'image_path': imagePath,
        'prix_achat': prixAchat,
        'prix_vente': prixVente,
        'quantite': quantite,
        'seuil_alerte': seuilAlerte,
      };
}
