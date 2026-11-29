/// Un code promo (exemple : BIENVENUE = -20 %).
class Coupon {
  final int? id;
  final int proId; // le professionnel qui a créé le code
  final String code;
  final int percent; // pourcentage de réduction
  final String expiresAt; // date limite, format 2027-12-31
  final bool active;

  const Coupon({
    this.id,
    required this.proId,
    required this.code,
    required this.percent,
    required this.expiresAt,
    this.active = true,
  });

  factory Coupon.fromMap(Map<String, Object?> map) => Coupon(
        id: map['id'] as int?,
        proId: map['pro_id'] as int,
        code: map['code'] as String,
        percent: map['percent'] as int,
        expiresAt: map['expires_at'] as String,
        active: (map['active'] as int) == 1,
      );

  Map<String, Object?> toMap() => {
        'pro_id': proId,
        'code': code.toUpperCase(),
        'percent': percent,
        'expires_at': expiresAt,
        'active': active ? 1 : 0,
      };

  /// Un code est valable s'il est actif et si sa date limite n'est pas passée.
  bool get isValid {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return active && !DateTime.parse(expiresAt).isBefore(today);
  }
}