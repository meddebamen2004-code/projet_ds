import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/coupon.dart';
import '../../models/reservation.dart';
import '../../models/service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../services/notification_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_colors.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/booking_calendar.dart';
import 'confirmation_page.dart';

/// Page de réservation : date, créneau, code promo, récapitulatif.
/// Si [reservation] est renseignée, la page sert à MODIFIER ce rendez-vous.
class BookingPage extends StatefulWidget {
  final Service service;
  final Reservation? reservation;

  const BookingPage({super.key, required this.service, this.reservation});

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> {
  late DateTime _day; // jour choisi
  String? _time; // créneau choisi (ex : "11:00")
  List<String> _slots = []; // créneaux libres ce jour-là
  bool _loadingSlots = false;
  bool _saving = false;
  Coupon? _coupon; // code promo appliqué
  final _codeCtrl = TextEditingController();

  bool get _editing => widget.reservation != null;

  /// Montant de la réduction (en DT)
  double get _discount =>
      _coupon == null ? 0 : widget.service.price * _coupon!.percent / 100;

  /// Total à payer
  double get _total =>
      _editing ? widget.reservation!.total : widget.service.price - _discount;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    // Modification : on part de la date actuelle du rendez-vous, sinon aujourd'hui.
    _day = _editing
        ? DateTime.parse(widget.reservation!.date)
        : DateTime(now.year, now.month, now.day);
    _time = widget.reservation?.time;
    _loadSlots();
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  /// Recalcule les créneaux libres pour le jour choisi.
  Future<void> _loadSlots() async {
    setState(() => _loadingSlots = true);
    final slots = await context.read<BookingProvider>().slotsFor(
        widget.service, _day,
        ignoreId: widget.reservation?.id);
    if (!mounted) return;
    setState(() {
      _slots = slots;
      // Si le créneau choisi n'existe pas ce jour-là, on le désélectionne
      if (_time != null && !slots.contains(_time)) _time = null;
      _loadingSlots = false;
    });
  }

  /// Vérifie le code promo saisi.
  Future<void> _applyCoupon() async {
    final code = _codeCtrl.text.trim();
    if (code.isEmpty) return;
    final coupon = await context
        .read<BookingProvider>()
        .checkCoupon(code, widget.service);
    if (!mounted) return;
    setState(() => _coupon = coupon);
    NotificationService.show(
        context,
        coupon == null
            ? 'Code promo invalide ou expiré.'
            : 'Code ${coupon.code} appliqué : -${coupon.percent} %');
  }

  /// Enregistre la réservation (ou la modification).
  Future<void> _confirm() async {
    if (_time == null) {
      NotificationService.show(context, 'Choisissez un créneau horaire.');
      return;
    }
    final booking = context.read<BookingProvider>();
    final userId = context.read<AuthProvider>().user!.id!;
    setState(() => _saving = true);

    final error = _editing
        ? await booking.modifyReservation(
            userId: userId,
            reservation: widget.reservation!,
            service: widget.service,
            day: _day,
            time: _time!)
        : await booking.book(
            userId: userId,
            service: widget.service,
            day: _day,
            time: _time!,
            total: _total,
            couponCode: _coupon?.code);

    if (!mounted) return;
    setState(() => _saving = false);

    if (error != null) {
      NotificationService.show(context, error);
      _loadSlots(); // on rafraîchit les créneaux
      return;
    }
    if (_editing) {
      NotificationService.show(context, 'Rendez-vous modifié.');
      Navigator.of(context).pop();
    } else {
      // On remplace cette page par la page de confirmation
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => ConfirmationPage(
            service: widget.service, day: _day, time: _time!, total: _total),
      ));
    }
  }

  /// Une ligne "libellé ... valeur" du récapitulatif.
  Widget _line(String label, String value, {Color? color, bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.muted)),
          Text(value,
              style: TextStyle(
                  color: color,
                  fontWeight: bold ? FontWeight.w800 : FontWeight.w600)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.service;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(_editing ? 'Modifier le rendez-vous' : 'Réservation'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        children: [
          Text(service.name,
              style: textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          Text(
              '${service.providerName} · ${service.duration} min · ${formatPrice(service.price)}',
              style: textTheme.bodyMedium?.copyWith(color: AppColors.muted)),
          const SizedBox(height: 16),

          // 1. Le calendrier
          BookingCalendar(
            selectedDay: _day,
            onDaySelected: (day) {
              setState(() => _day = day);
              _loadSlots();
            },
          ),
          const SizedBox(height: 16),

          // 2. Les créneaux horaires
          Text('Créneaux disponibles',
              style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (_loadingSlots)
            const Center(child: CircularProgressIndicator())
          else if (_slots.isEmpty)
            const Text('Aucun créneau disponible ce jour-là.',
                style: TextStyle(color: AppColors.muted))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final slot in _slots)
                  ChoiceChip(
                    label: Text(slot),
                    selected: _time == slot,
                    selectedColor: AppColors.lightBg,
                    onSelected: (_) => setState(() => _time = slot),
                  ),
              ],
            ),
          const SizedBox(height: 16),

          // 3. Le code promo (seulement pour une nouvelle réservation)
          if (!_editing) ...[
            Row(
              children: [
                Expanded(
                    child: AppTextField(controller: _codeCtrl, hint: 'Code promo')),
                const SizedBox(width: 8),
                SizedBox(
                  width: 110,
                  child: AppButton(label: 'Appliquer', onPressed: _applyCoupon),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],

          // 4. Le récapitulatif du prix
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                if (!_editing) _line('Sous-total', formatPrice(service.price)),
                if (_coupon != null)
                  _line('Réduction ${_coupon!.code}', '-${formatPrice(_discount)}',
                      color: AppColors.success),
                _line(_editing ? 'Total payé' : 'Total', formatPrice(_total),
                    color: AppColors.primary, bold: true),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: AppButton(
            label: _editing ? 'Enregistrer la modification' : 'Confirmer la réservation',
            loading: _saving,
            onPressed: _confirm,
          ),
        ),
      ),
    );
  }
}