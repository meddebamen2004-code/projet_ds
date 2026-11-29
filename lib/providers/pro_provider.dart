import 'package:flutter/material.dart';

import '../models/availability.dart';
import '../models/coupon.dart';
import '../models/reservation.dart';
import '../models/service.dart';
import '../services/booking_service.dart';

/// Données de l'espace professionnel (services, planning, promos, réservations).
class ProProvider extends ChangeNotifier {
  final BookingService _service;

  ProProvider({BookingService? service})
      : _service = service ?? BookingService();

  List<Service> _services = [];
  List<Availability> _availabilities = [];
  List<Coupon> _coupons = [];
  List<Reservation> _reservations = [];
  ProStats _stats = const ProStats();

  List<Service> get services => _services;
  List<Availability> get availabilities => _availabilities;
  List<Coupon> get coupons => _coupons;
  List<Reservation> get reservations => _reservations;
  ProStats get stats => _stats;

  /// Charge toutes les données du professionnel connecté.
  Future<void> loadAll(int proId) async {
    _services = await _service.getProServices(proId);
    _availabilities = await _service.getAvailabilities(proId);
    _coupons = await _service.getProCoupons(proId);
    _reservations = await _service.getProReservations(proId);
    _stats = await _service.getProStats(proId);
    notifyListeners();
  }

  /// Exécute une action. Retourne un message d'erreur, ou null si tout va bien.
  Future<String?> _run(Future<void> Function() action) async {
    try {
      await action();
      return null;
    } on BookingException catch (e) {
      return e.message;
    }
  }

  // -------------------------------------------------------------- services

  Future<String?> saveService(Service service, int proId) => _run(() async {
        await _service.saveService(service);
        await loadAll(proId);
      });

  Future<String?> deleteService(Service service, int proId) =>
      _run(() async {
        await _service.deleteService(service.id!);
        await loadAll(proId);
      });

  // ------------------------------------------------------------- planning

  /// Modifie un jour DANS LA LISTE (pas encore enregistré en base).
  void updateAvailability(int index, Availability availability) {
    _availabilities[index] = availability;
    notifyListeners();
  }

  /// Enregistre les 7 jours en base.
  Future<String?> saveAvailabilities(int proId) =>
      _run(() => _service.saveAvailabilities(proId, _availabilities));

  // ----------------------------------------------------------- codes promo

  Future<String?> addCoupon(Coupon coupon, int proId) => _run(() async {
        await _service.addCoupon(coupon);
        await loadAll(proId);
      });

  Future<void> setCouponActive(Coupon coupon, bool active, int proId) async {
    await _service.setCouponActive(coupon.id!, active);
    await loadAll(proId);
  }

  Future<void> deleteCoupon(Coupon coupon, int proId) async {
    await _service.deleteCoupon(coupon.id!);
    await loadAll(proId);
  }

  // ---------------------------------------------------------- réservations

  Future<void> setReservationStatus(
      Reservation reservation, String status, int proId) async {
    await _service.setStatus(reservation.id, status);
    await loadAll(proId);
  }
}