/// Convertit une date en texte pour la base : 2026-11-05.
String dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

const _jours = ['lun.', 'mar.', 'mer.', 'jeu.', 'ven.', 'sam.', 'dim.'];
const _mois = [
  'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin',
  'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'
];

/// Affiche une date lisible : "2026-11-05" devient "jeu. 5 nov.".
String prettyDate(String key) {
  final d = DateTime.parse(key);
  return '${_jours[d.weekday - 1]} ${d.day} ${_mois[d.month - 1]}';
}

/// Les états possibles d'une réservation.
class ReservationStatus {
  static const pending = 'pending'; // en attente
  static const confirmed = 'confirmed'; // confirmée
  static const done = 'done'; // terminée
  static const cancelled = 'cancelled'; // annulée

  /// Texte affiché à l'écran pour chaque état.
  static String label(String status) {
    switch (status) {
      case pending:
        return 'En attente';
      case confirmed:
        return 'Confirmé';
      case done:
        return 'Terminé';
      case cancelled:
        return 'Annulé';
      default:
        return status;
    }
  }
}

/// Un rendez-vous réservé par un client.
class Reservation {
  final int id;
  final int userId;
  final int serviceId;
  final String date; // 2026-11-05
  final String time; // 11:00
  final String status;
  final double total;
  final String? couponCode;

  // Informations venant des jointures SQL (affichage dans les listes)
  final String serviceName;
  final String providerName;
  final String clientName;

  const Reservation({
    required this.id,
    required this.userId,
    required this.serviceId,
    required this.date,
    required this.time,
    required this.status,
    required this.total,
    this.couponCode,
    this.serviceName = '',
    this.providerName = '',
    this.clientName = '',
  });

  factory Reservation.fromMap(Map<String, Object?> map) => Reservation(
        id: map['id'] as int,
        userId: map['user_id'] as int,
        serviceId: map['service_id'] as int,
        date: map['date'] as String,
        time: map['time'] as String,
        status: map['status'] as String,
        total: (map['total'] as num).toDouble(),
        couponCode: map['coupon_code'] as String?,
        serviceName: (map['service_name'] as String?) ?? '',
        providerName: (map['provider_name'] as String?) ?? '',
        clientName: (map['client_name'] as String?) ?? '',
      );

  /// Date et heure du rendez-vous sous forme de DateTime.
  DateTime get dateTime => DateTime.parse('$date $time:00');

  /// "À venir" = encore actif et dans le futur.
  bool get isUpcoming =>
      (status == ReservationStatus.pending ||
          status == ReservationStatus.confirmed) &&
      dateTime.isAfter(DateTime.now());
}