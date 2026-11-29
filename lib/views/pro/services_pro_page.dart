import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pro_provider.dart';
import '../../services/notification_service.dart';
import '../../widgets/app_colors.dart';
import 'service_form_page.dart';

/// Liste des services du professionnel : ajouter, modifier, supprimer.
class ServicesProPage extends StatelessWidget {
  const ServicesProPage({super.key});

  void _openForm(BuildContext context, [Service? service]) {
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ServiceFormPage(service: service)));
  }

  /// Suppression avec confirmation.
  Future<void> _delete(BuildContext context, Service service) async {
    final pro = context.read<ProProvider>();
    final proId = context.read<AuthProvider>().user!.id!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer ce service ?'),
        content: Text(service.name),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Non')),
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Oui, supprimer')),
        ],
      ),
    );
    if (confirmed != true) return;
    final error = await pro.deleteService(service, proId);
    if (error != null && context.mounted) {
      NotificationService.show(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final services = context.watch<ProProvider>().services;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 90),
          children: [
            Text('Mes services',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            if (services.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 32),
                child: Center(
                  child: Text('Aucun service. Touchez « Ajouter ».',
                      style: TextStyle(color: AppColors.muted)),
                ),
              ),
            for (final s in services)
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
                          Row(
                            children: [
                              Flexible(
                                child: Text(s.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                              ),
                              // Étoile = service "phare"
                              if (s.isFeatured)
                                const Padding(
                                  padding: EdgeInsets.only(left: 4),
                                  child: Icon(Icons.star,
                                      size: 16, color: AppColors.accent),
                                ),
                            ],
                          ),
                          Text(
                              '${s.category} · ${s.duration} min · ${formatPrice(s.price)}',
                              style: const TextStyle(
                                  color: AppColors.muted, fontSize: 12)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _openForm(context, s),
                    ),
                    IconButton(
                      icon: Icon(Icons.delete_outline, color: Colors.red.shade400),
                      onPressed: () => _delete(context, s),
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