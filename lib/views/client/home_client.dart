import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../widgets/app_colors.dart';
import '../../widgets/promo_banner.dart';
import '../../widgets/service_card.dart';
import 'favorites_page.dart';
import 'history_page.dart';
import 'profile_page.dart';
import 'service_detail_page.dart';

/// Onglet sélectionné dans la barre du bas (0 = Accueil, 1 = Rendez-vous...).
/// Il est global pour que d'autres écrans puissent changer d'onglet
/// (ex : "Voir mes rendez-vous" après une réservation).
final clientTab = ValueNotifier<int>(0);

/// Espace client : la barre de navigation du bas + les 4 onglets.
class HomeClient extends StatefulWidget {
  const HomeClient({super.key});

  @override
  State<HomeClient> createState() => _HomeClientState();
}

class _HomeClientState extends State<HomeClient> {
  @override
  void initState() {
    super.initState();
    clientTab.value = 0;
    // Charge les données dès que l'écran est affiché
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userId = context.read<AuthProvider>().user!.id!;
      context.read<BookingProvider>().loadAll(userId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: clientTab,
      builder: (context, index, child) {
        return Scaffold(
          // IndexedStack garde chaque onglet en mémoire quand on change d'onglet
          body: IndexedStack(
            index: index,
            children: const [
              _HomeTab(),
              HistoryPage(),
              FavoritesPage(),
              ProfilePage(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            backgroundColor: Colors.white,
            indicatorColor: AppColors.lightBg,
            selectedIndex: index,
            onDestinationSelected: (i) => clientTab.value = i,
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Accueil'),
              NavigationDestination(
                  icon: Icon(Icons.event_note_outlined),
                  selectedIcon: Icon(Icons.event_note),
                  label: 'Rendez-vous'),
              NavigationDestination(
                  icon: Icon(Icons.favorite_border),
                  selectedIcon: Icon(Icons.favorite),
                  label: 'Favoris'),
              NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: 'Profil'),
            ],
          ),
        );
      },
    );
  }
}

/// Onglet Accueil : recherche, catégories, bannière promo, services.
class _HomeTab extends StatelessWidget {
  const _HomeTab();

  /// Une carte service cliquable (ouvre le détail) avec gestion du favori.
  Widget _card(BuildContext context, BookingProvider booking, int userId,
      Service service) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ServiceCard(
        service: service,
        isFavorite: booking.isFavorite(service.id!),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => ServiceDetailPage(service: service))),
        onFavorite: () => booking.toggleFavorite(userId, service),
      ),
    );
  }

  /// Un bouton de catégorie ("Tous" = value null).
  Widget _chip(BookingProvider booking, String label, String? value) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: booking.category == value,
        selectedColor: AppColors.primary,
        labelStyle: TextStyle(
            color: booking.category == value ? Colors.white : AppColors.text),
        onSelected: (_) => booking.setCategory(value),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final booking = context.watch<BookingProvider>();
    final user = context.read<AuthProvider>().user!;
    final textTheme = Theme.of(context).textTheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.border),
    );

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        children: [
          Text('Bonjour ${user.name}',
              style: textTheme.bodyMedium?.copyWith(color: AppColors.muted)),
          Text('Que cherchez-vous ?',
              style: textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),

          // Barre de recherche : filtre la liste à chaque lettre tapée
          TextField(
            onChanged: booking.setSearch,
            decoration: InputDecoration(
              hintText: 'Rechercher un service',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              enabledBorder: border,
              focusedBorder: border,
            ),
          ),
          const SizedBox(height: 12),

          // Catégories
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _chip(booking, 'Tous', null),
                for (final c in Service.categories) _chip(booking, c, c),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Bannière promo (si un code est actif)
          if (booking.bannerCoupon != null) ...[
            PromoBanner(coupon: booking.bannerCoupon!),
            const SizedBox(height: 16),
          ],

          // Services phares (cachés quand on filtre ou recherche)
          if (!booking.hasFilter && booking.featured.isNotEmpty) ...[
            Text('Services phares',
                style: textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final s in booking.featured)
              _card(context, booking, user.id!, s),
            const SizedBox(height: 8),
          ],

          Text(booking.hasFilter ? 'Résultats' : 'Tous les services',
              style: textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (booking.services.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Aucun service trouvé.',
                  style: TextStyle(color: AppColors.muted)),
            ),
          for (final s in booking.services)
            _card(context, booking, user.id!, s),
        ],
      ),
    );
  }
}