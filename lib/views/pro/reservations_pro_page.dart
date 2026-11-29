import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/reservation.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pro_provider.dart';
import '../../widgets/app_colors.dart';
import '../../widgets/status_badge.dart';

/// Suivi de l'état des réservations : filtrer, marquer terminé ou annuler.
class ReservationsProPage extends StatefulWidget {
  const ReservationsProPage({super.key});

  @override
  State<ReservationsProPage> createState() => _ReservationsProPageState();
}

class _ReservationsProPageState extends State<ReservationsProPage> {
  String? _filter; // null = toutes les réservations

  static const _filters = <String?, String>{
    null: 'Toutes',
    ReservationStatus.confirmed: 'Confirmées',
    ReservationStatus.done: 'Terminées',
    ReservationStatus.cancelled: 'Annulées',
  };

  void _setStatus(Reservation r, String status) {
    final proId = context.read<AuthProvider>().user!.id!;
    context.read<ProProvider>().setReservationStatus(r, status, proId);
  }

  @override
  Widget build(BuildContext context) {
    final all = context.watch<ProProvider>().reservations;
    final list =
        _filter == null ? all : all.where((r) => r.status == _filter).toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Réservations'),
      ),
      body: Column(
        children: [
          // Boutons de filtre
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                for (final e in _filters.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(e.value),
                      selected: _filter == e.key,
                      selectedColor: AppColors.lightBg,
                      onSelected: (_) => setState(() => _filter = e.key),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? const Center(
                    child: Text('Aucune réservation.',
                        style: TextStyle(color: AppColors.muted)))
                : ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      for (final r in list)
                        Container(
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
                                        Text(
                                            '${r.clientName} · ${prettyDate(r.date)} · ${r.time}',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700)),
                                        Text('${r.serviceName} · ${r.total.toStringAsFixed(0)} DT',
                                            style: const TextStyle(
                                                color: AppColors.muted,
                                                fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                  StatusBadge(status: r.status),
                                ],
                              ),
                              // Actions possibles seulement sur une réservation confirmée
                              if (r.status == ReservationStatus.confirmed) ...[
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () =>
                                            _setStatus(r, ReservationStatus.done),
                                        child: const Text('Marquer terminé'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => _setStatus(
                                            r, ReservationStatus.cancelled),
                                        style: OutlinedButton.styleFrom(
                                            foregroundColor:
                                                const Color(0xFFA93226)),
                                        child: const Text('Annuler'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}