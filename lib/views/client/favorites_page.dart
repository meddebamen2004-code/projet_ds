import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../widgets/app_colors.dart';
import '../../widgets/service_card.dart';
import 'service_detail_page.dart';

/// Liste des services mis en favori par le client.
class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final booking = context.watch<BookingProvider>();
    final userId = context.read<AuthProvider>().user!.id!;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        children: [
          Text('Mes favoris',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          if (booking.favorites.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 32),
              child: Center(
                child: Text('Touchez le coeur d\'un service pour l\'ajouter ici.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted)),
              ),
            ),
          for (final s in booking.favorites)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ServiceCard(
                service: s,
                isFavorite: true,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => ServiceDetailPage(service: s))),
                onFavorite: () => booking.toggleFavorite(userId, s),
              ),
            ),
        ],
      ),
    );
  }
}