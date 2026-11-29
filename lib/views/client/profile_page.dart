import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_colors.dart';
import 'login_page.dart';

/// Profil de l'utilisateur connecté + bouton de déconnexion.
/// (Utilisable aussi par l'espace professionnel.)
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  /// Déconnexion : on efface la session puis on revient à l'écran de connexion.
  Future<void> _logout(BuildContext context) async {
    await context.read<AuthProvider>().signOut();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthProvider>().user!;
    final textTheme = Theme.of(context).textTheme;
    // Initiales dans le rond : "Sarra Ben Ali" donne "S"
    final initial = user.name.isEmpty ? '?' : user.name[0].toUpperCase();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 24),
            CircleAvatar(
              radius: 40,
              backgroundColor: AppColors.lightBg,
              child: Text(initial,
                  style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 30,
                      fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 12),
            Text(user.name,
                style: textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800)),
            Text(user.email,
                style: textTheme.bodyMedium?.copyWith(color: AppColors.muted)),
            const SizedBox(height: 4),
            Text(user.role == UserRole.pro ? 'Compte professionnel' : 'Compte client',
                style: textTheme.bodySmall?.copyWith(color: AppColors.primary)),
            const Spacer(),
            AppButton(
                label: 'Se déconnecter',
                outlined: true,
                onPressed: () => _logout(context)),
          ],
        ),
      ),
    );
  }
}