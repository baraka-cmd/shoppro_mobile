// ============================================
// MODÈLE POUR LES SLIDES D'ONBOARDING
// ============================================
// Design inspiré des grandes applications (Food Express, Airbnb).
// Chaque slide contient :
// - Une grande illustration
// - Un fond organique (blob) aux couleurs pastel
// - Un titre court et percutant
// - Une description brève
// ============================================

// ============================================
// IMPORTS
// ============================================

import 'package:flutter/material.dart';

// ============================================
// MODÈLE PRINCIPAL
// ============================================

class OnboardingModel {
  // ============================================
  // PROPRIÉTÉS
  // ============================================

  /// Chemin de l'image d'illustration (grande, format large)
  final String imagePath;

  /// Titre court et percutant
  final String title;

  /// Description brève (1-2 lignes max)
  final String description;

  /// Couleur d'accent (pour le dot actif et les détails)
  final Color accentColor;

  // ============================================
  // CONSTRUCTEUR
  // ============================================

  const OnboardingModel({
    required this.imagePath,
    required this.title,
    required this.description,
    required this.accentColor,
  });

  // ============================================
  // SLIDES D'ONBOARDING (4 slides)
  // ============================================

  static List<OnboardingModel> get slides => [
    // ============================================
    // SLIDE 1 : Découvrir plusieurs boutiques
    // ============================================
    const OnboardingModel(
      imagePath: 'assets/images/onboarding/shopping-multiple-stores.png',
      title: 'Découvrez plusieurs\nboutiques',
      description:
          'Parcourez les produits de vendeurs différents,\nréunis sur ShopPro.',
      accentColor: Color(0xFF2563EB), // Bleu Royal
    ),

    // ============================================
    // SLIDE 2 : Garder ses favoris
    // ============================================
    const OnboardingModel(
      imagePath: 'assets/images/onboarding/wishlist-favorites.png',
      title: 'Gardez vos envies\nà portée de main',
      description:
          'Ajoutez vos produits favoris pour les retrouver\nfacilement plus tard.',
      accentColor: Color(0xFF7C3AED), // Violet
    ),

    // ============================================
    // SLIDE 3 : Trouver le bon produit
    // ============================================
    const OnboardingModel(
      imagePath: 'assets/images/onboarding/product-discovery.png',
      title: 'Trouvez le produit\nqui vous convient',
      description:
          'Explorez les produits et comparez les offres\navant de faire votre choix.',
      accentColor: Color(0xFFA855F7), // Violet
    ),

    // ============================================
    // SLIDE 4 : Suivre sa livraison
    // ============================================
    const OnboardingModel(
      imagePath: 'assets/images/onboarding/delivery-tracking.png',
      title: 'Suivez vos commandes\njusqu’à la livraison',
      description:
          'Consultez l’avancement de chaque colis\ndans le détail de votre commande.',
      accentColor: Color(0xFF4F46E5), // Indigo
    ),
  ];
}
