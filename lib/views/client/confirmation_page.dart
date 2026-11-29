import 'package:flutter/material.dart';

import '../../models/reservation.dart';
import '../../models/service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_colors.dart';
import 'home_client.dart';

/// Page affichée juste après une réservation réussie.
class ConfirmationPage extends StatelessWidget {
  final Service service;
  final DateTime day;
  final String time;
  final double total;

  const ConfirmationPage({
    super.key,
    required this.service,
    required this.day,
    required this.time,
    required this.total,
  });

  Widget _line(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.muted)),
          Text(value,
              style: TextStyle(color: color, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 32),
              // Grand rond vert avec la coche
              Container(
                width: 88,
                height: 88,
                decoration: const BoxDecoration(
                    color: AppColors.success, shape: BoxShape.circle),
                child: const Icon(Icons.check, color: Colors.white, size: 48),
              ),
              const SizedBox(height: 16),
              Text('Réservation confirmée',
                  style: textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('Retrouvez ce rendez-vous dans « Rendez-vous ».',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(color: AppColors.muted)),
              const SizedBox(height: 24),

              // Récapitulatif
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    _line('Service', service.name),
                    _line('Prestataire', service.providerName),
                    _line('Date', prettyDate(dateKey(day))),
                    _line('Heure', time),
                    _line('Total', formatPrice(total), color: AppColors.primary),
                  ],
                ),
              ),
              const Spacer(),

              // On revient à l'accueil client (première page) en affichant l'onglet voulu
              AppButton(
                label: 'Voir mes rendez-vous',
                onPressed: () {
                  clientTab.value = 1;
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
              ),
              const SizedBox(height: 12),
              AppButton(
                label: 'Retour à l\'accueil',
                outlined: true,
                onPressed: () {
                  clientTab.value = 0;
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}