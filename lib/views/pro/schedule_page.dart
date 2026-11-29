import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/availability.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pro_provider.dart';
import '../../services/notification_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_colors.dart';

/// Gestion des disponibilités : pour chaque jour, ouvert ou fermé + horaires.
/// Les clients ne voient que les créneaux situés dans ces horaires.
class SchedulePage extends StatelessWidget {
  const SchedulePage({super.key});

  /// Ouvre l'horloge pour changer l'heure de début ou de fin d'un jour.
  Future<void> _pickTime(BuildContext context, int index, Availability a,
      {required bool isStart}) async {
    final parts = (isStart ? a.startTime : a.endTime).split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime:
          TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])),
    );
    if (picked == null || !context.mounted) return;

    // Format "09:05" (toujours 2 chiffres)
    final text =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    context.read<ProProvider>().updateAvailability(
        index, isStart ? a.copyWith(startTime: text) : a.copyWith(endTime: text));
  }

  Future<void> _save(BuildContext context) async {
    final pro = context.read<ProProvider>();
    final proId = context.read<AuthProvider>().user!.id!;

    // Vérification : l'heure de fin doit être après l'heure de début
    for (final a in pro.availabilities) {
      if (a.active && a.endTime.compareTo(a.startTime) <= 0) {
        NotificationService.show(
            context, '${a.dayName} : la fin doit être après le début.');
        return;
      }
    }
    final error = await pro.saveAvailabilities(proId);
    if (context.mounted) {
      NotificationService.show(context, error ?? 'Disponibilités enregistrées.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final days = context.watch<ProProvider>().availabilities;

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Disponibilités',
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800)),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                for (var i = 0; i < days.length; i++)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        // Interrupteur ouvert / fermé
                        Switch(
                          value: days[i].active,
                          onChanged: (v) => context
                              .read<ProProvider>()
                              .updateAvailability(i, days[i].copyWith(active: v)),
                        ),
                        Expanded(
                          child: Text(days[i].dayName,
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                        ),
                        if (days[i].active) ...[
                          OutlinedButton(
                            onPressed: () => _pickTime(context, i, days[i],
                                isStart: true),
                            child: Text(days[i].startTime),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4),
                            child: Text('→'),
                          ),
                          OutlinedButton(
                            onPressed: () => _pickTime(context, i, days[i],
                                isStart: false),
                            child: Text(days[i].endTime),
                          ),
                        ] else
                          const Padding(
                            padding: EdgeInsets.only(right: 12),
                            child: Text('Fermé',
                                style: TextStyle(color: AppColors.muted)),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: AppButton(
                label: 'Enregistrer', onPressed: () => _save(context)),
          ),
        ],
      ),
    );
  }
}