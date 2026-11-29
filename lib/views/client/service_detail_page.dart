import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:provider/provider.dart';

import '../../models/service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_colors.dart';
import 'booking_page.dart';

/// Détail d'un service : photo, prix, note, description, bouton "Réserver".
class ServiceDetailPage extends StatelessWidget {
  final Service service;
  const ServiceDetailPage({super.key, required this.service});

  /// Grande photo en haut de la page (ou un rectangle de couleur sans photo).
  Widget _photo() {
    final path = service.imagePath;
    if (path != null && File(path).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.file(File(path),
            height: 180, width: double.infinity, fit: BoxFit.cover),
      );
    }
    return Container(
      height: 180,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.lightBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(service.name[0].toUpperCase(),
          style: const TextStyle(
              color: AppColors.primary, fontSize: 56, fontWeight: FontWeight.w800)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final booking = context.watch<BookingProvider>();
    final userId = context.read<AuthProvider>().user!.id!;
    final isFavorite = booking.isFavorite(service.id!);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            onPressed: () => booking.toggleFavorite(userId, service),
            icon: Icon(
              isFavorite ? Icons.favorite : Icons.favorite_border,
              color: isFavorite ? Colors.red.shade400 : AppColors.muted,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        children: [
          _photo(),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(service.name,
                    style: textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
              ),
              Text(formatPrice(service.price),
                  style: textTheme.titleLarge?.copyWith(
                      color: AppColors.primary, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 4),
          Text('${service.providerName} · ${service.duration} min',
              style: textTheme.bodyMedium?.copyWith(color: AppColors.muted)),
          const SizedBox(height: 8),

          // Étoiles de la note (package flutter_rating_bar)
          Row(
            children: [
              RatingBarIndicator(
                rating: service.rating,
                itemCount: 5,
                itemSize: 20,
                itemBuilder: (context, index) =>
                    const Icon(Icons.star, color: AppColors.accent),
              ),
              const SizedBox(width: 8),
              Text(service.rating.toStringAsFixed(1)),
            ],
          ),
          const SizedBox(height: 16),
          Text('Description',
              style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            service.description.isEmpty
                ? 'Aucune description.'
                : service.description,
            style: textTheme.bodyMedium?.copyWith(height: 1.5),
          ),
        ],
      ),
      // Bouton fixé en bas de l'écran
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: AppButton(
            label: 'Réserver ce service',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => BookingPage(service: service))),
          ),
        ),
      ),
    );
  }
}