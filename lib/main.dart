import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'models/user.dart';
import 'providers/auth_provider.dart';
import 'providers/booking_provider.dart';
import 'providers/pro_provider.dart';
import 'views/client/home_client.dart';
import 'views/client/login_page.dart';
import 'views/pro/dashboard_pro.dart';
import 'widgets/app_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Nécessaire pour afficher le calendrier et les dates en français
  await initializeDateFormatting('fr_FR');
  runApp(const ServiceBookingApp());
}

class ServiceBookingApp extends StatelessWidget {
  const ServiceBookingApp({super.key});

  ThemeData _buildTheme() => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
          secondary: AppColors.accent,
          surface: AppColors.background,
        ),
        scaffoldBackgroundColor: AppColors.background,
      );

  @override
  Widget build(BuildContext context) {
    // Les "providers" sont disponibles dans toute l'application
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()..restoreSession()),
        ChangeNotifierProvider(create: (_) => BookingProvider()),
        ChangeNotifierProvider(create: (_) => ProProvider()),
      ],
      child: MaterialApp(
        title: 'DEVMOB-ServiceBooking',
        debugShowCheckedModeBanner: false,
        theme: _buildTheme(),
        home: const _Root(),
      ),
    );
  }
}

/// Premier écran : attend la lecture de la session sauvegardée, puis ouvre
/// l'espace client ou pro d'un utilisateur mémorisé, sinon la connexion.
class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final ready = context.select<AuthProvider, bool>((a) => a.isReady);
    if (!ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final user = context.read<AuthProvider>().user;
    if (user == null) return const LoginPage();
    return user.role == UserRole.pro ? const DashboardPro() : const HomeClient();
  }
}