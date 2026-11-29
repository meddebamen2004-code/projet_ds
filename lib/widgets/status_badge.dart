import 'package:flutter/material.dart';

import '../models/reservation.dart';
import 'app_colors.dart';

/// Petite pastille colorée qui affiche l'état d'une réservation.
class StatusBadge extends StatelessWidget {
  final String status;
  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    // Couleur de fond et couleur du texte selon l'état
    Color background;
    Color foreground;
    switch (status) {
      case ReservationStatus.confirmed:
        background = const Color(0xFFDDF3EA);
        foreground = const Color(0xFF14694A);
        break;
      case ReservationStatus.pending:
        background = const Color(0xFFFDEFD3);
        foreground = const Color(0xFF8A5600);
        break;
      case ReservationStatus.cancelled:
        background = const Color(0xFFFDE2E2);
        foreground = const Color(0xFFA93226);
        break;
      default: // terminé
        background = AppColors.lightBg;
        foreground = AppColors.primary;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        ReservationStatus.label(status),
        style: TextStyle(
            color: foreground, fontSize: 11, fontWeight: FontWeight.w800),
      ),
    );
  }
}