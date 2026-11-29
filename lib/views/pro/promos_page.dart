import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/coupon.dart';
import '../../models/reservation.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pro_provider.dart';
import '../../services/notification_service.dart';
import '../../widgets/app_colors.dart';
import '../../widgets/app_text_field.dart';

/// Gestion des promotions : créer, activer/désactiver et supprimer des codes promo.
class PromosPage extends StatelessWidget {
  const PromosPage({super.key});

  /// Fenêtre de création d'un code promo.
  Future<void> _add(BuildContext context) async {
    final pro = context.read<ProProvider>();
    final proId = context.read<AuthProvider>().user!.id!;
    final codeCtrl = TextEditingController();
    final percentCtrl = TextEditingController();
    var expires = DateTime.now().add(const Duration(days: 30));

    // StatefulBuilder : permet de mettre à jour la date affichée dans la fenêtre
    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Nouveau code promo'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(controller: codeCtrl, hint: 'Code (ex : NOEL10)'),
              const SizedBox(height: 12),
              AppTextField(
                  controller: percentCtrl,
                  hint: 'Réduction en %',
                  keyboardType: TextInputType.number),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.event),
                label: Text('Jusqu\'au ${prettyDate(dateKey(expires))}'),
                onPressed: () async {
                  final date = await showDatePicker(
                    context: ctx,
                    initialDate: expires,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 730)),
                  );
                  if (date != null) setDialogState(() => expires = date);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Annuler')),
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Créer')),
          ],
        ),
      ),
    );
    if (created != true || !context.mounted) return;

    // Vérification des valeurs saisies
    final percent = int.tryParse(percentCtrl.text);
    if (codeCtrl.text.trim().isEmpty ||
        percent == null ||
        percent < 1 ||
        percent > 100) {
      NotificationService.show(context, 'Code ou pourcentage invalide (1 à 100).');
      return;
    }
    final error = await pro.addCoupon(
      Coupon(
        proId: proId,
        code: codeCtrl.text.trim().toUpperCase(),
        percent: percent,
        expiresAt: dateKey(expires),
      ),
      proId,
    );
    if (error != null && context.mounted) NotificationService.show(context, error);
  }

  @override
  Widget build(BuildContext context) {
    final coupons = context.watch<ProProvider>().coupons;
    final proId = context.read<AuthProvider>().user!.id!;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(context),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Nouvelle'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 90),
          children: [
            Text('Promotions',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            if (coupons.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 32),
                child: Center(
                  child: Text('Aucun code promo.',
                      style: TextStyle(color: AppColors.muted)),
                ),
              ),
            for (final c in coupons)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.code,
                              style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text(
                            DateTime.parse(c.expiresAt).isBefore(today)
                                ? '-${c.percent} % · expiré'
                                : '-${c.percent} % · jusqu\'au ${prettyDate(c.expiresAt)}',
                            style: const TextStyle(
                                color: AppColors.muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    // Interrupteur actif / inactif
                    Switch(
                      value: c.active,
                      onChanged: (v) => context
                          .read<ProProvider>()
                          .setCouponActive(c, v, proId),
                    ),
                    IconButton(
                      icon: Icon(Icons.delete_outline, color: Colors.red.shade400),
                      onPressed: () =>
                          context.read<ProProvider>().deleteCoupon(c, proId),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}