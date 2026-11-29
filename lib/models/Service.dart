/// Un service proposé par un professionnel (exemple : "Coupe et brushing").
class Service {
  /// Les catégories affichées sur l'accueil.
  static const categories = ['Coiffure', 'Réparation', 'Cours'];

  final int? id; // null tant que le service n'est pas enregistré
  final int proId; // id du professionnel propriétaire
  final String name;
  final String category;
  final String description;
  final double price; // prix en DT
  final int duration; // durée en minutes
  final String? imagePath; // chemin de la photo (facultatif)
  final bool isFeatured; // true = service "phare" mis en avant
  final double rating; // note moyenne sur 5
  final String providerName; // nom du professionnel (vient de la table users)

  const Service({
    this.id,
    required this.proId,
    required this.name,
    required this.category,
    this.description = '',
    required this.price,
    required this.duration,
    this.imagePath,
    this.isFeatured = false,
    this.rating = 0,
    this.providerName = '',
  });

  /// Transforme une ligne SQLite en objet Service.
  factory Service.fromMap(Map<String, Object?> map) => Service(
        id: map['id'] as int?,
        proId: map['pro_id'] as int,
        name: map['name'] as String,
        category: map['category'] as String,
        description: map['description'] as String,
        price: (map['price'] as num).toDouble(),
        duration: map['duration'] as int,
        imagePath: map['image_path'] as String?,
        isFeatured: (map['is_featured'] as int) == 1,
        rating: (map['rating'] as num).toDouble(),
        providerName: (map['provider_name'] as String?) ?? '',
      );

  /// Transforme l'objet en Map pour l'enregistrer dans SQLite.
  Map<String, Object?> toMap() => {
        'pro_id': proId,
        'name': name,
        'category': category,
        'description': description,
        'price': price,
        'duration': duration,
        'image_path': imagePath,
        'is_featured': isFeatured ? 1 : 0,
        'rating': rating,
      };
}

/// Affiche un prix : 35 devient "35 DT", 12.5 devient "12.50 DT".
String formatPrice(double value) =>
    '${value.toStringAsFixed(value % 1 == 0 ? 0 : 2)} DT';