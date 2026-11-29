import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/reservation.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../widgets/app_colors.dart';
import '../../widgets/status_badge.dart';
import 'booking_page.dart';

/// Historique des rendez-vous : onglets "À venir" et "Passés".
class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  /// Modifier : on ouvre la page de réservation en mode modification.
  Future<void> _modify(BuildContext context, Reservation r) async {
    final service = await context.read<BookingProvider>().getService(r.serviceId);
    if (service == null || !context.mounted) return;
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => BookingPage(service: service, reservation: r)));
  }

  /// Annuler : on demande confirmation avant.
  Future<void> _cancel(BuildContext context, Reservation r) async {
    final booking = context.read<BookingProvider>();
    final userId = context.read<AuthProvider>().user!.id!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Annuler ce rendez-vous ?'),
        content: Text('${r.serviceName} · ${prettyDate(r.date)} à ${r.time}'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Non')),
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Oui, annuler')),
        ],
      ),
    );
    if (confirmed == true) await booking.cancelReservation(r, userId);
  }

  /// Une carte de rendez-vous. [withActions] affiche Modifier / Annuler.
  Widget _card(BuildContext context, Reservation r, bool withActions) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.serviceName,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14)),
                    const SizedBox(height: 2),
                    Text(
                        '${r.providerName} · ${prettyDate(r.date)} · ${r.time}',
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 12)),
                  ],
                ),
              ),
              StatusBadge(status: r.status),
            ],
          ),
          if (withActions) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                      onPressed: () => _modify(context, r),
                      child: const Text('Modifier')),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _cancel(context, r),
                    style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFA93226)),
                    child: const Text('Annuler'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _list(BuildContext context, List<Reservation> items, bool upcoming) {
    if (items.isEmpty) {
      return Center(
        child: Text(upcoming ? 'Aucun rendez-vous à venir.' : 'Aucun rendez-vous passé.',
            style: const TextStyle(color: AppColors.muted)),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [for (final r in items) _card(context, r, upcoming)],
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = context.watch<BookingProvider>().reservations;

    // À venir : du plus proche au plus lointain. Passés : du plus récent au plus ancien.
    final upcoming = all.where((r) => r.isUpcoming).toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    final past = all.where((r) => !r.isUpcoming).toList()
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));

    return DefaultTabController(
      length: 2,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Mes rendez-vous',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
              ),
            ),
            const TabBar(
              labelColor: AppColors.primary,
              indicatorColor: AppColors.primary,
              tabs: [Tab(text: 'À venir'), Tab(text: 'Passés')],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _list(context, upcoming, true),
                  _list(context, past, false),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}