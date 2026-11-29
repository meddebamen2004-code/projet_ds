/// Disponibilité d'un professionnel pour UN jour de la semaine.
class Availability {
  static const dayNames = [
    'Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche'
  ];

  final int weekday; // 1 = lundi ... 7 = dimanche (comme DateTime.weekday)
  final String startTime; // heure de début, ex : "09:00"
  final String endTime; // heure de fin, ex : "18:00"
  final bool active; // false = le professionnel ne travaille pas ce jour-là

  const Availability({
    required this.weekday,
    this.startTime = '09:00',
    this.endTime = '18:00',
    this.active = false,
  });

  String get dayName => dayNames[weekday - 1];

  /// Copie de l'objet avec quelques valeurs changées.
  Availability copyWith({String? startTime, String? endTime, bool? active}) =>
      Availability(
        weekday: weekday,
        startTime: startTime ?? this.startTime,
        endTime: endTime ?? this.endTime,
        active: active ?? this.active,
      );

  factory Availability.fromMap(Map<String, Object?> map) => Availability(
        weekday: map['weekday'] as int,
        startTime: map['start_time'] as String,
        endTime: map['end_time'] as String,
        active: (map['active'] as int) == 1,
      );
}