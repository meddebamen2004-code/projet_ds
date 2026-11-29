import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/reservation.dart';
import '../../models/service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pro_provider.dart';
import '../../widgets/app_colors.dart';
import '../../widgets/status_badge.dart';
import '../client/profile_page.dart';
import 'promos_page.dart';
import 'reservations_pro_page.dart';
import 'schedule_page.dart';
import 'services_pro_page.dart';

/// Espace professionnel : barre de navigation du bas + 4 onglets.
class DashboardPro extends StatefulWidget {
  const DashboardPro({super.key});

  @override
  State<DashboardPro> createState() => _DashboardProState();
}

class _DashboardProState extends State<DashboardPro> {
  int _index = 0; // onglet affiché

  @override
  void initState() {
    super.initState();
    // Charge les données du professionnel dès que l'écran est affiché
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final proId = context.read<AuthProvider>().user!.id!;
      context.read<ProProvider>().loadAll(proId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          _StatsTab(),
          ServicesProPage(),
          SchedulePage(),
          PromosPage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: AppColors.lightBg,
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart),
              label: 'Stats'),
          NavigationDestination(
              icon: Icon(Icons.content_cut_outlined),
              selectedIcon: Icon(Icons.content_cut),
              label: 'Services'),
          NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month),
              label: 'Planning'),
          NavigationDestination(
              icon: Icon(Icons.local_offer_outlined),
              selectedIcon: Icon(Icons.local_offer),
              label: 'Promos'),
        ],
      ),
    );
  }
}

/// Onglet Stats : chiffres de la semaine, graphique, prochains rendez-vous.
class _StatsTab extends StatelessWidget {
  const _StatsTab();

  static const _dayLabels = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  /// Une carte de chiffre clé (ex : "24 Réservations").
  Widget _kpi(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(label,
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  /// Le graphique en barres (package fl_chart) : réservations par jour.
  Widget _chart(List<int> perDay) {
    final highest = perDay.fold<int>(0, (a, b) => a > b ? a : b);
    const hidden = AxisTitles(sideTitles: SideTitles(showTitles: false));

    return Container(
      height: 170,
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: BarChart(
        BarChartData(
          maxY: (highest + 1).toDouble(),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(enabled: false),
          titlesData: FlTitlesData(
            leftTitles: hidden,
            rightTitles: hidden,
            topTitles: hidden,
            // Les lettres L M M J V S D sous les barres
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) => Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(_dayLabels[value.toInt()],
                      style: const TextStyle(
                          color: AppColors.muted, fontSize: 12)),
                ),
              ),
            ),
          ),
          // Une barre par jour de la semaine
          barGroups: [
            for (var i = 0; i < 7; i++)
              BarChartGroupData(x: i, barRods: [
                BarChartRodData(
                  toY: perDay[i].toDouble(),
                  color: AppColors.primary,
                  width: 16,
                  borderRadius: BorderRadius.circular(4),
                ),
              ]),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pro = context.watch<ProProvider>();
    final user = context.read<AuthProvider>().user!;
    final textTheme = Theme.of(context).textTheme;

    // Prochains rendez-vous : les 3 plus proches
    final upcoming = pro.reservations.where((r) => r.isUpcoming).toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        children: [
          // En-tête : nom + bouton profil
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.name,
                      style: textTheme.bodyMedium
                          ?.copyWith(color: AppColors.muted)),
                  Text('Tableau de bord',
                      style: textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800)),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.account_circle_outlined, size: 30),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: const Text('Profil')),
                    body: const ProfilePage(),
                  ),
                )),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              _kpi('${pro.stats.reservations}', 'Réservations / semaine'),
              const SizedBox(width: 8),
              _kpi(formatPrice(pro.stats.revenue), 'Revenus / semaine'),
            ],
          ),
          const SizedBox(height: 16),
          Text('Réservations par jour',
              style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          _chart(pro.stats.perDay),
          const SizedBox(height: 16),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Prochains rendez-vous',
                  style: textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
              TextButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const ReservationsProPage())),
                child: const Text('Voir tout'),
              ),
            ],
          ),
          if (upcoming.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('Aucun rendez-vous à venir.',
                  style: TextStyle(color: AppColors.muted)),
            ),
          for (final r in upcoming.take(3))
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${r.clientName} · ${prettyDate(r.date)} · ${r.time}',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(r.serviceName,
                            style: const TextStyle(
                                color: AppColors.muted, fontSize: 12)),
                      ],
                    ),
                  ),
                  StatusBadge(status: r.status),
                ],
              ),
            ),
        ],
      ),
    );
  }
}