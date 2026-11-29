import 'package:flutter/material.dart';

import '../models/coupon.dart';
import 'app_colors.dart';

/// Bannière bleue de l'accueil qui met en avant un code promo.
class PromoBanner extends StatelessWidget {
  final Coupon coupon;
  const PromoBanner({super.key, required this.coupon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('-${coupon.percent} % sur votre réservation',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 14)),
                const SizedBox(height: 2),
                const Text('Code à saisir lors de la réservation',
                    style: TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Badge jaune avec le code
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(coupon.code,
                style: const TextStyle(
                    color: AppColors.text, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}