class Statistiques {
  final int nbProduits;
  final int valeurStock; // quantité × prix d'achat, en Ariary
  final int nbAlertes;
  final int ventesDuJour; // total en Ariary
  final int nbVentesDuJour;
  final int ventesHier;

  const Statistiques({
    required this.nbProduits,
    required this.valeurStock,
    required this.nbAlertes,
    required this.ventesDuJour,
    required this.nbVentesDuJour,
    required this.ventesHier,
  });
}
