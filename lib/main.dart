import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'models/user.dart';
import 'providers/auth_provider.dart';
import 'views/client/home_client.dart';
import 'views/client/login_page.dart';
import 'views/pro/dashboard_pro.dart';
import 'widgets/app_colors.dart';

void main() {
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
    return ChangeNotifierProvider(
      create: (_) => AuthProvider()..restoreSession(),
      child: MaterialApp(
        title: 'DEVMOB-ServiceBooking',
        debugShowCheckedModeBanner: false,
        theme: _buildTheme(),
        home: const _Root(),
      ),
    );
  }
}

/// First screen: waits for the saved session, then opens the right space
/// (client or pro) for a remembered user, or the login page otherwise.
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