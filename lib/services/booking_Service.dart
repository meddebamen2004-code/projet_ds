import 'package:sqflite/sqflite.dart';

import '../models/availability.dart';
import '../models/coupon.dart';
import '../models/reservation.dart';
import '../models/service.dart';
import 'database_service.dart';

/// Erreur "métier" (ex : créneau déjà pris), avec un message lisible.
class BookingException implements Exception {
  final String message;
  BookingException(this.message);
}

/// Statistiques de la semaine affichées sur le dashboard du professionnel.
class ProStats {
  final int reservations; // nombre de réservations cette semaine
  final double revenue; // revenus de la semaine (DT)
  final List<int> perDay; // réservations de lundi (0) à dimanche (6)

  const ProStats({
    this.reservations = 0,
    this.revenue = 0,
    this.perDay = const [0, 0, 0, 0, 0, 0, 0],
  });
}

/// Toutes les requêtes SQL liées aux services, réservations et codes promo.
class BookingService {
  final DatabaseService _dbService;
  bool _seeded = false;

  BookingService({DatabaseService? db})
      : _dbService = db ?? DatabaseService.instance;

  /// Ouvre la base et ajoute les données de démonstration une seule fois.
  Future<Database> get _db async {
    final db = await _dbService.database;
    if (!_seeded) _seeded = await _seedDemoData(db);
    return db;
  }

  // ------------------------------------------------------- données de démo

  Future<bool> _seedDemoData(Database db) async {
    final count =
        Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM services')) ?? 0;
    if (count > 0) return true; // déjà rempli

    // Le compte pro de démonstration est créé par AuthService.
    final pro = await db.query('users',
        columns: ['id'], where: 'email = ?', whereArgs: ['pro@demo.com'], limit: 1);
    if (pro.isEmpty) return false; // on réessaiera plus tard
    final proId = pro.first['id'] as int;

    final demoServices = [
      {
        'name': 'Coupe et brushing',
        'category': 'Coiffure',
        'description': 'Coupe, shampoing et brushing par une coiffeuse expérimentée.',
        'price': 35.0,
        'duration': 45,
        'is_featured': 1,
        'rating': 4.8,
      },
      {
        'name': 'Réparation écran',
        'category': 'Réparation',
        'description': 'Remplacement d\'écran de téléphone, pièce garantie 6 mois.',
        'price': 80.0,
        'duration': 60,
        'is_featured': 1,
        'rating': 4.6,
      },
      {
        'name': 'Cours de maths',
        'category': 'Cours',
        'description': 'Cours particulier de mathématiques, tous niveaux.',
        'price': 25.0,
        'duration': 60,
        'is_featured': 1,
        'rating': 4.9,
      },
    ];
    for (final s in demoServices) {
      await db.insert('services', {...s, 'pro_id': proId});
    }

    // Disponible du lundi (1) au samedi (6), de 09:00 à 18:00
    for (var day = 1; day <= 6; day++) {
      await db.insert('availabilities', {
        'pro_id': proId,
        'weekday': day,
        'start_time': '09:00',
        'end_time': '18:00',
        'active': 1,
      });
    }

    await db.insert('coupons', {
      'pro_id': proId,
      'code': 'BIENVENUE',
      'percent': 20,
      'expires_at': '2027-12-31',
      'active': 1,
    });
    return true;
  }

  // -------------------------------------------------------------- services

  /// Requête de base : un service + le nom de son professionnel.
  static const _serviceSelect =
      'SELECT s.*, u.name AS provider_name FROM services s JOIN users u ON u.id = s.pro_id';

  /// Liste des services, filtrée par catégorie et/ou par mot recherché.
  Future<List<Service>> getServices({String? category, String search = ''}) async {
    final db = await _db;
    final conditions = <String>[];
    final args = <Object>[];
    if (category != null) {
      conditions.add('s.category = ?');
      args.add(category);
    }
    if (search.trim().isNotEmpty) {
      conditions.add('s.name LIKE ?');
      args.add('%${search.trim()}%');
    }
    final whereSql =
        conditions.isEmpty ? '' : ' WHERE ${conditions.join(' AND ')}';
    final rows =
        await db.rawQuery('$_serviceSelect$whereSql ORDER BY s.name', args);
    return rows.map(Service.fromMap).toList();
  }

  /// Services "phares" (mis en avant par le professionnel).
  Future<List<Service>> getFeaturedServices() async {
    final db = await _db;
    final rows = await db
        .rawQuery('$_serviceSelect WHERE s.is_featured = 1 ORDER BY s.name');
    return rows.map(Service.fromMap).toList();
  }

  Future<Service?> getService(int id) async {
    final db = await _db;
    final rows = await db.rawQuery('$_serviceSelect WHERE s.id = ?', [id]);
    return rows.isEmpty ? null : Service.fromMap(rows.first);
  }

  // -------------------------------------------------------------- favoris

  Future<Set<int>> getFavoriteIds(int userId) async {
    final db = await _db;
    final rows = await db
        .query('favorites', where: 'user_id = ?', whereArgs: [userId]);
    return {for (final r in rows) r['service_id'] as int};
  }

  Future<List<Service>> getFavoriteServices(int userId) async {
    final db = await _db;
    final rows = await db.rawQuery(
        '$_serviceSelect JOIN favorites f ON f.service_id = s.id WHERE f.user_id = ? ORDER BY s.name',
        [userId]);
    return rows.map(Service.fromMap).toList();
  }

  /// Ajoute ou retire un favori. Retourne true si le service est maintenant favori.
  Future<bool> toggleFavorite(int userId, int serviceId) async {
    final db = await _db;
    final existing = await db.query('favorites',
        where: 'user_id = ? AND service_id = ?', whereArgs: [userId, serviceId]);
    if (existing.isEmpty) {
      await db.insert('favorites', {'user_id': userId, 'service_id': serviceId});
      return true;
    }
    await db.delete('favorites',
        where: 'user_id = ? AND service_id = ?', whereArgs: [userId, serviceId]);
    return false;
  }

  // ------------------------------------------------------------- créneaux

  int _toMinutes(String hhmm) {
    final parts = hhmm.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  String _toLabel(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

  /// Calcule les créneaux libres d'un service pour un jour donné.
  /// Principe : on découpe la plage de disponibilité du professionnel en
  /// créneaux de la durée du service, puis on enlève ceux déjà réservés.
  /// [ignoreReservationId] sert lors d'une modification (on libère l'ancien créneau).
  Future<List<String>> getAvailableSlots(Service service, DateTime day,
      {int? ignoreReservationId}) async {
    final db = await _db;

    // 1. Le professionnel travaille-t-il ce jour-là ? (1 = lundi ... 7 = dimanche)
    final availability = await db.query('availabilities',
        where: 'pro_id = ? AND weekday = ? AND active = 1',
        whereArgs: [service.proId, day.weekday],
        limit: 1);
    if (availability.isEmpty) return [];
    final start = _toMinutes(availability.first['start_time'] as String);
    final end = _toMinutes(availability.first['end_time'] as String);

    // 2. Heures déjà réservées ce jour-là chez ce professionnel
    final booked = await db.rawQuery(
        'SELECT r.id, r.time FROM reservations r JOIN services s ON s.id = r.service_id '
        'WHERE s.pro_id = ? AND r.date = ? AND r.status != ?',
        [service.proId, dateKey(day), ReservationStatus.cancelled]);
    final taken = <String>{
      for (final r in booked)
        if (r['id'] != ignoreReservationId) r['time'] as String
    };

    // 3. Création des créneaux, un toutes les "duration" minutes
    final now = DateTime.now();
    final slots = <String>[];
    for (var m = start; m + service.duration <= end; m += service.duration) {
      final slotDate = DateTime(day.year, day.month, day.day, m ~/ 60, m % 60);
      if (slotDate.isBefore(now)) continue; // heure déjà passée
      final label = _toLabel(m);
      if (!taken.contains(label)) slots.add(label);
    }
    return slots;
  }

  // ----------------------------------------------------------- codes promo

  /// Cherche un code valable pour ce professionnel (actif et non expiré).
  Future<Coupon?> findCoupon(String code, int proId) async {
    final db = await _db;
    final rows = await db.query('coupons',
        where: 'UPPER(code) = ? AND pro_id = ?',
        whereArgs: [code.trim().toUpperCase(), proId],
        limit: 1);
    if (rows.isEmpty) return null;
    final coupon = Coupon.fromMap(rows.first);
    return coupon.isValid ? coupon : null;
  }

  /// Un code à afficher dans la bannière de l'accueil.
  Future<Coupon?> getBannerCoupon() async {
    final db = await _db;
    final rows = await db.query('coupons', where: 'active = 1');
    for (final row in rows) {
      final coupon = Coupon.fromMap(row);
      if (coupon.isValid) return coupon;
    }
    return null;
  }

  // ---------------------------------------------------------- réservations

  /// Requête de base : réservation + nom du service + nom du pro + nom du client.
  static const _reservationSelect = '''
    SELECT r.*, s.name AS service_name, p.name AS provider_name, c.name AS client_name
    FROM reservations r
    JOIN services s ON s.id = r.service_id
    JOIN users p ON p.id = s.pro_id
    JOIN users c ON c.id = r.user_id
  ''';

  Future<List<Reservation>> getUserReservations(int userId) async {
    final db = await _db;
    final rows = await db.rawQuery(
        '$_reservationSelect WHERE r.user_id = ? ORDER BY r.date, r.time',
        [userId]);
    return rows.map(Reservation.fromMap).toList();
  }

  /// Enregistre une réservation (après avoir vérifié que le créneau est libre).
  Future<int> createReservation({
    required int userId,
    required Service service,
    required DateTime day,
    required String time,
    required double total,
    String? couponCode,
  }) async {
    final free = await getAvailableSlots(service, day);
    if (!free.contains(time)) {
      throw BookingException('Ce créneau vient d\'être pris. Choisissez-en un autre.');
    }
    final db = await _db;
    return db.insert('reservations', {
      'user_id': userId,
      'service_id': service.id,
      'date': dateKey(day),
      'time': time,
      'status': ReservationStatus.confirmed,
      'total': total,
      'coupon_code': couponCode,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// Change la date et l'heure d'une réservation existante.
  Future<void> updateReservation(
      Reservation reservation, Service service, DateTime day, String time) async {
    final free = await getAvailableSlots(service, day,
        ignoreReservationId: reservation.id);
    if (!free.contains(time)) {
      throw BookingException('Ce créneau n\'est plus disponible.');
    }
    final db = await _db;
    await db.update('reservations', {'date': dateKey(day), 'time': time},
        where: 'id = ?', whereArgs: [reservation.id]);
  }

  /// Change l'état d'une réservation (annulée, terminée...).
  Future<void> setStatus(int reservationId, String status) async {
    final db = await _db;
    await db.update('reservations', {'status': status},
        where: 'id = ?', whereArgs: [reservationId]);
  }

  // =====================================================================
  //                        PARTIE PROFESSIONNEL
  // =====================================================================

  /// Les services créés par ce professionnel.
  Future<List<Service>> getProServices(int proId) async {
    final db = await _db;
    final rows = await db.rawQuery(
        '$_serviceSelect WHERE s.pro_id = ? ORDER BY s.name', [proId]);
    return rows.map(Service.fromMap).toList();
  }

  /// Ajoute un service (id == null) ou modifie un service existant.
  Future<void> saveService(Service service) async {
    final db = await _db;
    if (service.id == null) {
      await db.insert('services', service.toMap());
    } else {
      await db.update('services', service.toMap(),
          where: 'id = ?', whereArgs: [service.id]);
    }
  }

  /// Supprime un service, sauf s'il a déjà des réservations.
  Future<void> deleteService(int id) async {
    final db = await _db;
    final used = Sqflite.firstIntValue(await db.rawQuery(
            'SELECT COUNT(*) FROM reservations WHERE service_id = ?', [id])) ??
        0;
    if (used > 0) {
      throw BookingException(
          'Ce service a déjà des réservations : il ne peut pas être supprimé.');
    }
    await db.delete('favorites', where: 'service_id = ?', whereArgs: [id]);
    await db.delete('services', where: 'id = ?', whereArgs: [id]);
  }

  /// Les disponibilités : retourne toujours 7 jours (lundi à dimanche).
  Future<List<Availability>> getAvailabilities(int proId) async {
    final db = await _db;
    final rows = await db
        .query('availabilities', where: 'pro_id = ?', whereArgs: [proId]);
    final saved = <int, Availability>{
      for (final r in rows) (r['weekday'] as int): Availability.fromMap(r)
    };
    return [
      for (var day = 1; day <= 7; day++) saved[day] ?? Availability(weekday: day)
    ];
  }

  /// Enregistre les 7 jours (REPLACE = écrase la ligne existante du même jour).
  Future<void> saveAvailabilities(int proId, List<Availability> items) async {
    final db = await _db;
    for (final a in items) {
      await db.insert(
        'availabilities',
        {
          'pro_id': proId,
          'weekday': a.weekday,
          'start_time': a.startTime,
          'end_time': a.endTime,
          'active': a.active ? 1 : 0,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  // ----------------------------------------------------- codes promo du pro

  Future<List<Coupon>> getProCoupons(int proId) async {
    final db = await _db;
    final rows = await db.query('coupons',
        where: 'pro_id = ?', whereArgs: [proId], orderBy: 'id DESC');
    return rows.map(Coupon.fromMap).toList();
  }

  Future<void> addCoupon(Coupon coupon) async {
    final db = await _db;
    try {
      await db.insert('coupons', coupon.toMap());
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw BookingException('Ce code existe déjà.');
      }
      rethrow;
    }
  }

  Future<void> setCouponActive(int id, bool active) async {
    final db = await _db;
    await db.update('coupons', {'active': active ? 1 : 0},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteCoupon(int id) async {
    final db = await _db;
    await db.delete('coupons', where: 'id = ?', whereArgs: [id]);
  }

  // ------------------------------------------------- réservations du pro

  /// Toutes les réservations faites sur les services de ce professionnel.
  Future<List<Reservation>> getProReservations(int proId) async {
    final db = await _db;
    final rows = await db.rawQuery(
        '$_reservationSelect WHERE s.pro_id = ? ORDER BY r.date DESC, r.time DESC',
        [proId]);
    return rows.map(Reservation.fromMap).toList();
  }

  /// Statistiques de la semaine en cours (du lundi au dimanche).
  Future<ProStats> getProStats(int proId) async {
    final db = await _db;
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final sunday = monday.add(const Duration(days: 6));

    final rows = await db.rawQuery(
        'SELECT r.date, r.total FROM reservations r '
        'JOIN services s ON s.id = r.service_id '
        'WHERE s.pro_id = ? AND r.date BETWEEN ? AND ? AND r.status != ?',
        [proId, dateKey(monday), dateKey(sunday), ReservationStatus.cancelled]);

    final perDay = List<int>.filled(7, 0);
    var revenue = 0.0;
    for (final r in rows) {
      final day = DateTime.parse(r['date'] as String);
      perDay[day.weekday - 1]++; // lundi = case 0
      revenue += (r['total'] as num).toDouble();
    }
    return ProStats(
        reservations: rows.length, revenue: revenue, perDay: perDay);
  }
}