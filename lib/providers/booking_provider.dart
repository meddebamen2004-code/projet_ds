import 'package:flutter/material.dart';

import '../models/coupon.dart';
import '../models/reservation.dart';
import '../models/service.dart';
import '../services/booking_service.dart';

/// Garde en mémoire les données affichées par les écrans client
/// (services, favoris, réservations...) et prévient les écrans quand elles changent.
class BookingProvider extends ChangeNotifier {
  final BookingService _service;

  BookingProvider({BookingService? service})
      : _service = service ?? BookingService();

  List<Service> _services = [];
  List<Service> _featured = [];
  List<Service> _favorites = [];
  Set<int> _favoriteIds = {};
  List<Reservation> _reservations = [];
  Coupon? _bannerCoupon;
  String? _category; // null = toutes les catégories
  String _search = '';

  List<Service> get services => _services;
  List<Service> get featured => _featured;
  List<Service> get favorites => _favorites;
  List<Reservation> get reservations => _reservations;
  Coupon? get bannerCoupon => _bannerCoupon;
  String? get category => _category;

  bool isFavorite(int serviceId) => _favoriteIds.contains(serviceId);

  /// Vrai si l'utilisateur a choisi une catégorie ou tapé une recherche.
  bool get hasFilter => _category != null || _search.trim().isNotEmpty;

  /// Charge toutes les données de l'espace client.
  Future<void> loadAll(int userId) async {
    _featured = await _service.getFeaturedServices();
    _bannerCoupon = await _service.getBannerCoupon();
    _favoriteIds = await _service.getFavoriteIds(userId);
    _favorites = await _service.getFavoriteServices(userId);
    _reservations = await _service.getUserReservations(userId);
    _services =
        await _service.getServices(category: _category, search: _search);
    notifyListeners();
  }

  // ----------------------------------------------------------- recherche

  Future<void> _reloadServices() async {
    _services =
        await _service.getServices(category: _category, search: _search);
    notifyListeners();
  }

  Future<void> setCategory(String? category) {
    _category = category;
    return _reloadServices();
  }

  Future<void> setSearch(String text) {
    _search = text;
    return _reloadServices();
  }

  // ------------------------------------------------------------- favoris

  Future<void> toggleFavorite(int userId, Service service) async {
    final isNowFavorite = await _service.toggleFavorite(userId, service.id!);
    if (isNowFavorite) {
      _favoriteIds.add(service.id!);
    } else {
      _favoriteIds.remove(service.id!);
    }
    _favorites = await _service.getFavoriteServices(userId);
    notifyListeners();
  }

  // ------------------------------------------------- réservation (client)

  Future<Service?> getService(int id) => _service.getService(id);

  Future<List<String>> slotsFor(Service service, DateTime day, {int? ignoreId}) =>
      _service.getAvailableSlots(service, day, ignoreReservationId: ignoreId);

  Future<Coupon?> checkCoupon(String code, Service service) =>
      _service.findCoupon(code, service.proId);

  /// Crée une réservation. Retourne null si tout va bien, sinon un message d'erreur.
  Future<String?> book({
    required int userId,
    required Service service,
    required DateTime day,
    required String time,
    required double total,
    String? couponCode,
  }) async {
    try {
      await _service.createReservation(
        userId: userId,
        service: service,
        day: day,
        time: time,
        total: total,
        couponCode: couponCode,
      );
      _reservations = await _service.getUserReservations(userId);
      notifyListeners();
      return null;
    } on BookingException catch (e) {
      return e.message;
    }
  }

  /// Modifie la date/heure d'une réservation. Retourne null si tout va bien.
  Future<String?> modifyReservation({
    required int userId,
    required Reservation reservation,
    required Service service,
    required DateTime day,
    required String time,
  }) async {
    try {
      await _service.updateReservation(reservation, service, day, time);
      _reservations = await _service.getUserReservations(userId);
      notifyListeners();
      return null;
    } on BookingException catch (e) {
      return e.message;
    }
  }

  Future<void> cancelReservation(Reservation reservation, int userId) async {
    await _service.setStatus(reservation.id, ReservationStatus.cancelled);
    _reservations = await _service.getUserReservations(userId);
    notifyListeners();
  }
}