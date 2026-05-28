import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/theme_provider.dart';
import '../../core/theme/app_colors.dart';
// ignore_for_file: use_build_context_synchronously
import '../auth/auth_controller.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final user = auth.user;
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: auth.loading 
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.3)),
            ),
            child: Row(children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: AppColors.gold.withValues(alpha: 0.2),
                backgroundImage: user?.avatarUrl != null
                    ? CachedNetworkImageProvider(user!.avatarUrl!) : null,
                child: user?.avatarUrl == null
                    ? const Icon(Icons.person, size: 32, color: AppColors.gold) : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(user?.displayName ?? 'Invité',
                    style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 2),
                  Text(user?.email ?? '',
                    style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text((user?.role ?? 'client').toUpperCase(),
                      style: const TextStyle(color: AppColors.gold, fontSize: 11, letterSpacing: 1.4)),
                  ),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 24),
          _section('Mon compte', [
            _tile(Icons.person_outline, 'Modifier mon profil', () {}),
            _tile(Icons.lock_outline, 'Changer mon mot de passe', () {}),
            _tile(Icons.verified_user_outlined, 'Vérification KYC', () => context.push('/kyc')),
            _tile(Icons.description_outlined, 'Contrats & signatures', () => context.push('/contracts')),
          ]),
          _section('Mes activités', [
            _tile(Icons.event_note_outlined, 'Mes réservations', () => context.push('/dashboard')),
            _tile(Icons.calendar_month_outlined, 'Mes visites', () => context.push('/dashboard')),
            if (user?.role == 'agent' || user?.role == 'owner')
              _tile(Icons.dashboard_outlined, 'Espace agent', () => context.push('/agent')),
            if (user?.role == 'admin')
              _tile(Icons.admin_panel_settings_outlined, 'Espace admin', () => context.push('/admin')),
            _tile(Icons.chat_bubble_outline, 'Messages', () => context.push('/messages')),
            _tile(Icons.receipt_long_outlined, 'Mes factures', () => context.push('/invoices')),
          ]),
          _section('Préférences', [
            ListTile(
              leading: const Icon(Icons.dark_mode_outlined),
              title: const Text('Mode sombre'),
              trailing: Switch.adaptive(
                value: themeMode == ThemeMode.dark,
                activeColor: AppColors.gold,
                onChanged: (v) => ref.read(themeModeProvider.notifier)
                    .set(v ? ThemeMode.dark : ThemeMode.light),
              ),
            ),
            _tile(Icons.language, 'Langue (FR, AR, EN)', () {}, trailing: 'Phase 4'),
            _tile(Icons.notifications_outlined, 'Notifications', () {}),
          ]),
          _section('Aide', [
            _tile(Icons.help_outline, 'Centre d\'aide', () {}),
            _tile(Icons.privacy_tip_outlined, 'Confidentialité', () {}),
            _tile(Icons.description_outlined, 'Conditions', () {}),
          ]),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await ref.read(authControllerProvider.notifier).logout();
              if (context.mounted) context.go('/auth/login');
            },
            label: const Text('Se déconnecter'),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text('LuxDar v0.1.0 — Phase 1',
              style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 0, 8),
        child: Text(title, style: const TextStyle(
          color: AppColors.gold, fontWeight: FontWeight.w600, fontSize: 12, letterSpacing: 1.2,
        )),
      ),
      ...children,
      const SizedBox(height: 4),
    ],
  );

  Widget _tile(IconData icon, String label, VoidCallback onTap, {String? trailing}) => ListTile(
    leading: Icon(icon),
    title: Text(label),
    trailing: trailing != null
        ? Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(trailing, style: const TextStyle(color: AppColors.gold, fontSize: 11)),
          )
        : const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}
