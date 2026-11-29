import 'dart:io';

import 'package:flutter/material.dart';

import '../models/service.dart';
import 'app_colors.dart';

/// Carte d'un service : miniature, nom, prestataire, note, prix et favori.
class ServiceCard extends StatelessWidget {
  final Service service;
  final bool isFavorite;
  final VoidCallback onTap; // clic sur la carte
  final VoidCallback onFavorite; // clic sur le coeur

  const ServiceCard({
    super.key,
    required this.service,
    required this.isFavorite,
    required this.onTap,
    required this.onFavorite,
  });

  /// Photo du service si elle existe, sinon la première lettre du nom.
  Widget _thumbnail() {
    final path = service.imagePath;
    if (path != null && File(path).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(File(path), width: 52, height: 52, fit: BoxFit.cover),
      );
    }
    return Container(
      width: 52,
      height: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.lightBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        service.name[0].toUpperCase(),
        style: const TextStyle(
            color: AppColors.primary, fontSize: 20, fontWeight: FontWeight.w800),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              _thumbnail(),
              const SizedBox(width: 12),
              // Nom + prestataire + note (prend toute la place restante)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(service.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14)),
                    const SizedBox(height: 2),
                    Text('${service.providerName} · ${service.duration} min',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 12)),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.star, size: 14, color: AppColors.accent),
                        const SizedBox(width: 2),
                        Text(service.rating.toStringAsFixed(1),
                            style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              ),
              // Prix + coeur
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(formatPrice(service.price),
                      style: const TextStyle(
                          color: AppColors.primary, fontWeight: FontWeight.w800)),
                  IconButton(
                    onPressed: onFavorite,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: isFavorite ? Colors.red.shade400 : AppColors.muted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}