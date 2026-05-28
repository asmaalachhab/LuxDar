import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../auth/auth_controller.dart';

final adminStatsProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  try {
    final r = await ref.watch(apiClientProvider).dio.get('/admin/stats');
    return Map<String, dynamic>.from(r.data['data']);
  } catch (_) {
    return null;
  }
});

final adminPendingPropertiesProvider = FutureProvider<List<dynamic>>((ref) async {
  try {
    final r = await ref.watch(apiClientProvider).dio.get('/admin/properties/pending');
    return r.data['data'] as List;
  } catch (_) {
    return [];
  }
});

final adminUsersProvider = FutureProvider<List<dynamic>>((ref) async {
  try {
    final r = await ref.watch(apiClientProvider).dio.get('/admin/users');
    return r.data['data'] as List;
  } catch (_) {
    return [];
  }
});

final adminHeatmapProvider = FutureProvider<List<dynamic>>((ref) async {
  try {
    final r = await ref.watch(apiClientProvider).dio.get('/admin/heatmap');
    return r.data['data'] as List;
  } catch (_) {
    return [];
  }
});

final adminReportsProvider = FutureProvider<List<dynamic>>((ref) async {
  try {
    final r = await ref.watch(apiClientProvider).dio.get('/admin/reports');
    return r.data['data'] as List;
  } catch (_) {
    return [];
  }
});

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          actions: [
            IconButton(
              onPressed: () => context.push('/analytics'),
              icon: const Icon(Icons.analytics_outlined), tooltip: 'Analytics',

            ),
            Consumer(
              builder: (context, ref, _) => IconButton(
              onPressed: () async {
              await ref.read(authControllerProvider.notifier).logout();
              if (context.mounted) {
                context.go('/auth/login');
              }},
              icon: const Icon(Icons.logout),
              tooltip: 'Déconnexion',
              ),
            ),
          ],
          title: const Text('Admin'),
          bottom: const TabBar(
            isScrollable: true,
            indicatorColor: AppColors.gold,
            tabs: [
              Tab(icon: Icon(Icons.dashboard), text: 'Stats'),
              Tab(icon: Icon(Icons.fact_check_outlined), text: 'Validation'),
              Tab(icon: Icon(Icons.group), text: 'Utilisateurs'),
              Tab(icon: Icon(Icons.flag), text: 'Moderation'),
              Tab(icon: Icon(Icons.local_fire_department), text: 'Stats villes'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _AdminStats(),
            _PendingTab(),
            _UsersTab(),
            _ReportsTab(),
            _HeatmapTab(),
          ],
        ),
      ),
    );
  }
}

class _AdminStats extends ConsumerWidget {
  const _AdminStats();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(adminStatsProvider);

    return RefreshIndicator(
      color: AppColors.gold,
      onRefresh: () async => ref.invalidate(adminStatsProvider),
      child: s.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.gold),
        ),
        error: (e, _) => const Center(child: Text('Acces admin requis')),
        data: (d) {
          if (d == null) return const Center(child: Text('—'));

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _box('Utilisateurs', '${d['total_users']}', Icons.group),
                  _box('Clients', '${d['total_clients']}', Icons.person),
                  _box('Agents', '${d['total_agents']}', Icons.badge),
                  _box('Biens actifs', '${d['active_properties']}', Icons.home_work),
                  _box('En attente', '${d['pending_properties']}', Icons.fact_check_outlined),
                  _box('Reservations', '${d['total_bookings']}', Icons.hotel),
                  _box('Signalements', '${d['pending_reports']}', Icons.flag, color: AppColors.danger),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.black, AppColors.gray800],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.gold),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Revenus plateforme',
                      style: TextStyle(color: AppColors.cream, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      PriceFormatter.dh(_toNum(d['total_revenue']).toDouble()),
                      style: const TextStyle(
                        color: AppColors.gold,
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
  num _toNum(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value;
    return num.tryParse(value.toString()) ?? 0;
  }
  Widget _box(String label, String value, IconData icon, {Color color = AppColors.gold}) {
    return SizedBox(
      width: 155,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            Text(label, style: const TextStyle(fontSize: 11, color: AppColors.gray500)),
          ],
        ),
      ),
    );
  }
}

class _PendingTab extends ConsumerWidget {
  const _PendingTab();

  Future<void> _validate(WidgetRef ref, String id, String action) async {
    try {
      await ref.read(apiClientProvider).dio.post(
        '/admin/properties/$id/validate',
        data: {'action': action},
      );
    } catch (_) {}

    ref.invalidate(adminPendingPropertiesProvider);
  }
  num _toNum(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value;
    return num.tryParse(value.toString()) ?? 0;
  }
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(adminPendingPropertiesProvider);

    return RefreshIndicator(
      color: AppColors.gold,
      onRefresh: () async => ref.invalidate(adminPendingPropertiesProvider),
      child: list.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
        error: (e, _) => const Center(child: Text('Erreur')),
        data: (items) {
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Aucune annonce en attente de validation.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              final p = items[i] as Map<String, dynamic>;

              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.gold.withValues(alpha: 0.15)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (p['cover_url'] != null)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: CachedNetworkImage(
                              imageUrl: p['cover_url'] as String,
                              width: 70,
                              height: 70,
                              fit: BoxFit.cover,
                              errorWidget: (_, __, ___) => Container(
                                width: 70,
                                height: 70,
                                color: AppColors.gray200,
                              ),
                            ),
                          ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p['title'] as String,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'par ${p['agent_first_name'] ?? '—'} ${p['agent_last_name'] ?? ''}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                PriceFormatter.forTransaction(
                                  _toNum(p['price']),
                                  '${p['transaction_type']}',
                                ),
                                style: const TextStyle(
                                  color: AppColors.gold,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _validate(ref, p['id'] as String, 'reject'),
                            icon: const Icon(Icons.close, color: AppColors.danger),
                            label: const Text(
                              'Rejeter',
                              style: TextStyle(color: AppColors.danger),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _validate(ref, p['id'] as String, 'approve'),
                            icon: const Icon(Icons.check),
                            label: const Text('Approuver'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}



class _UsersTab extends ConsumerWidget {
  const _UsersTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(adminUsersProvider);

    return RefreshIndicator(
      color: AppColors.gold,
      onRefresh: () async => ref.invalidate(adminUsersProvider),
      child: list.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
        error: (e, _) => const Center(child: Text('Erreur')),
        data: (items) => ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (_, i) {
            final u = items[i] as Map<String, dynamic>;
            final active = u['is_active'] == true;

            final firstName = '${u['first_name'] ?? ''}';
            final lastName = '${u['last_name'] ?? ''}';
            final email = '${u['email'] ?? ''}';
            final fullName = '$firstName $lastName'.trim();

            return ListTile(
              leading: CircleAvatar(
                backgroundColor: AppColors.gold.withValues(alpha: 0.15),
                child: Text(
                  firstName.isNotEmpty ? firstName[0].toUpperCase() : '?',
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              title: Text(fullName.isEmpty ? email : fullName),
              subtitle: Text('$email • ${u['role'] ?? ''}'),
              trailing: Switch.adaptive(
                value: active,
                activeColor: AppColors.gold,
                onChanged: (_) async {
                  try {
                    await ref.read(apiClientProvider).dio.post('/admin/users/${u['id']}/toggle');
                  } catch (_) {}

                  ref.invalidate(adminUsersProvider);
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ReportsTab extends ConsumerWidget {
  const _ReportsTab();

  Future<void> _resolve(WidgetRef ref, String id) async {
    try {
      await ref.read(apiClientProvider).dio.post('/admin/reports/$id/resolve');
    } catch (_) {}

    ref.invalidate(adminReportsProvider);
    ref.invalidate(adminStatsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(adminReportsProvider);

    return RefreshIndicator(
      color: AppColors.gold,
      onRefresh: () async => ref.invalidate(adminReportsProvider),
      child: list.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
        error: (e, _) => const Center(child: Text('Erreur moderation')),
        data: (items) {
          if (items.isEmpty) {
            return const Center(child: Text('Aucun signalement.'));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final r = items[i] as Map<String, dynamic>;
              final resolved = r['resolved'] == true;

              return Card(
                child: ListTile(
                  leading: Icon(
                    resolved ? Icons.check_circle : Icons.flag,
                    color: resolved ? AppColors.success : AppColors.danger,
                  ),
                  title: Text('${r['reason'] ?? 'Signalement'}'),
                  subtitle: Text(
                    '${r['property_title'] ?? 'Bien'} • '
                        '${r['user_email'] ?? 'Utilisateur'}\n'
                        '${r['details'] ?? ''}',
                  ),
                  isThreeLine: true,
                  trailing: resolved
                      ? const Text('Résolu')
                      : TextButton(
                    onPressed: () => _resolve(ref, r['id'] as String),
                    child: const Text('Résoudre'),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _HeatmapTab extends ConsumerWidget {
  const _HeatmapTab();
  num _toNum(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value;
    return num.tryParse(value.toString()) ?? 0;
  }
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(adminHeatmapProvider);

    return RefreshIndicator(
      color: AppColors.gold,
      onRefresh: () async => ref.invalidate(adminHeatmapProvider),
      child: list.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
        error: (e, _) => const Center(child: Text('Erreur')),
        data: (items) {
          if (items.isEmpty) return const Center(child: Text('Aucune donnee'));


          final maxViews = items.fold<num>(
            0,
                (m, e) => _toNum(e['views']) > m ? _toNum(e['views']) : m,
          ).toDouble();


          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (_, i) {
              final c = items[i] as Map<String, dynamic>;
              final v = _toNum(c['views']).toDouble();
              final ratio = maxViews == 0 ? 0.0 : v / maxViews;

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            c['city'] as String,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Text(
                          '${c['views']} vues',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: ratio,
                      backgroundColor: AppColors.gold.withValues(alpha: 0.1),
                      valueColor: const AlwaysStoppedAnimation(AppColors.gold),
                      minHeight: 8,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${c['properties']} biens • ${c['bookings']} reservations',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}