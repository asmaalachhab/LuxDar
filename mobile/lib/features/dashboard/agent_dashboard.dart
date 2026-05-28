import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../auth/auth_controller.dart';

final agentStatsProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  try {
    final r = await ref.watch(apiClientProvider).dio.get('/agent/stats');
    return Map<String, dynamic>.from(r.data['data']);
  } catch (_) {
    return null;
  }
});

final agentPropertiesProvider = FutureProvider<List<dynamic>>((ref) async {
  try {
    final r = await ref.watch(apiClientProvider).dio.get('/agent/properties');
    return r.data['data'] as List;
  } catch (_) {
    return [];
  }
});

final agentBookingsProvider = FutureProvider<List<dynamic>>((ref) async {
  try {
    final r = await ref.watch(apiClientProvider).dio.get('/agent/bookings');
    return r.data['data'] as List;
  } catch (_) {
    return [];
  }
});

final agentVisitsProvider = FutureProvider<List<dynamic>>((ref) async {
  try {
    final r = await ref.watch(apiClientProvider).dio.get('/agent/visits');
    return r.data['data'] as List;
  } catch (_) {
    return [];
  }
});

num _toNum(dynamic value) {
  if (value == null) return 0;
  if (value is num) return value;
  return num.tryParse(value.toString()) ?? 0;
}

class AgentDashboardScreen extends ConsumerWidget {
  const AgentDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 4,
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
          title: const Text('Espace agent'),
          bottom: const TabBar(
            indicatorColor: AppColors.gold,
            tabs: [
              Tab(icon: Icon(Icons.dashboard), text: 'Stats'),
              Tab(icon: Icon(Icons.home_work), text: 'Mes biens'),
              Tab(icon: Icon(Icons.event), text: 'Reservations'),
              Tab(icon: Icon(Icons.calendar_month), text: 'Calendrier'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _StatsTab(),
            _PropertiesTab(),
            _BookingsTab(),
            _CalendarTab(),
          ],
        ),
      ),
    );
  }
}

class _StatsTab extends ConsumerWidget {
  const _StatsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(agentStatsProvider);

    return RefreshIndicator(
      color: AppColors.gold,
      onRefresh: () async => ref.invalidate(agentStatsProvider),
      child: s.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.gold),
        ),
        error: (e, _) => const Center(child: Text('Profil agent requis')),
        data: (d) {
          if (d == null) return const Center(child: Text('Aucune donnee'));

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _kpiGrid([
                _Kpi(Icons.home_work, 'Annonces actives', '${d['active_listings'] ?? 0}'),
                _Kpi(Icons.visibility, 'Vues totales', '${d['total_views'] ?? 0}'),
                _Kpi(Icons.favorite, 'Favoris cumules', '${d['total_favorites'] ?? 0}'),
                _Kpi(Icons.event_available, 'Reservations', '${d['total_bookings'] ?? 0}'),
              ]),
              const SizedBox(height: 16),
             _RevenueCard(
                value: _toNum(d['total_revenue']).toDouble(),
              ),
              const SizedBox(height: 16),
              _Kpi(
                Icons.star,
                'Note moyenne',
                d['avg_rating'] != null
                    ? '${_toNum(d['avg_rating']).toDouble().toStringAsFixed(2)} / 5'
                    : '—',
                wide: true,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _kpiGrid(List<Widget> kpis) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: kpis.map((w) => SizedBox(width: 160, child: w)).toList(),
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi(this.icon, this.label, this.value, {this.wide = false});

  final IconData icon;
  final String label;
  final String value;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.gold),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11, color: AppColors.gray500)),
                Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RevenueCard extends StatelessWidget {
  const _RevenueCard({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return Container(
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
          const Text('Revenus cumules', style: TextStyle(color: AppColors.cream, fontSize: 13)),
          const SizedBox(height: 8),
          Text(
            PriceFormatter.dh(value),
            style: const TextStyle(color: AppColors.gold, fontSize: 32, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _PropertiesTab extends ConsumerWidget {
  const _PropertiesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(agentPropertiesProvider);

    return Scaffold(
      body: RefreshIndicator(
        color: AppColors.gold,
        onRefresh: () async => ref.invalidate(agentPropertiesProvider),
        child: list.when(
          loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
          error: (e, _) => const Center(child: Text('Erreur')),
          data: (items) {
            if (items.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'Aucun bien publie. Appuyez sur + pour en ajouter un.',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) => _AgentPropertyTile(
                p: items[i] as Map<String, dynamic>,
                ref: ref,
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.gold,
        foregroundColor: AppColors.black,
        onPressed: () => context.push('/agent/property/new'),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
    );
  }
}

class _AgentPropertyTile extends StatelessWidget {
  const _AgentPropertyTile({required this.p, required this.ref});

  final Map<String, dynamic> p;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => context.push('/property/${p['id']}'),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.gold.withValues(alpha: 0.15)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Row(
              children: [
                if (p['cover_url'] != null)
                  CachedNetworkImage(
                    imageUrl: p['cover_url'] as String,
                    width: 100,
                    height: 100,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => Container(
                      width: 100,
                      height: 100,
                      color: AppColors.gray200,
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p['title'] as String,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${p['city'] ?? ''} • ${p['status'] ?? ''}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                            PriceFormatter.forTransaction(
                              _toNum(p['price']),
                              '${p['transaction_type']}',
                            ),
                          style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Row(
                children: [
                  _mini(Icons.visibility, '${p['views_count']}'),
                  const SizedBox(width: 14),
                  _mini(Icons.favorite, '${p['favorites_count']}'),
                  const SizedBox(width: 14),
                  _mini(Icons.event, '${p['active_bookings']}'),
                  const SizedBox(width: 14),
                  _mini(Icons.calendar_today, '${p['pending_visits']}'),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    onPressed: () => context.push('/agent/property/${p['id']}/edit', extra: p),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
                    onPressed: () => _confirmDelete(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer le bien ?'),
        content: Text('Cette action va supprimer "${p['title']}".'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await ref.read(apiClientProvider).dio.delete('/agent/properties/${p['id']}');
      ref.invalidate(agentPropertiesProvider);
      ref.invalidate(agentStatsProvider);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bien supprimé')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Suppression impossible : $e')),
        );
      }
    }
  }

  Widget _mini(IconData i, String t) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(i, size: 13, color: AppColors.gray500),
        const SizedBox(width: 3),
        Text(t, style: const TextStyle(fontSize: 12, color: AppColors.gray500)),
      ],
    );
  }
}

class _BookingsTab extends ConsumerWidget {
  const _BookingsTab();

  Future<void> _respond(WidgetRef ref, String id, String action) async {
    try {
      await ref.read(apiClientProvider).dio.post(
        '/agent/bookings/$id/respond',
        data: {'action': action},
      );
    } catch (_) {}

    ref.invalidate(agentBookingsProvider);
    ref.invalidate(agentStatsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(agentBookingsProvider);

    return RefreshIndicator(
      color: AppColors.gold,
      onRefresh: () async => ref.invalidate(agentBookingsProvider),
      child: list.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
        error: (e, _) => const Center(child: Text('Erreur')),
        data: (items) {
          if (items.isEmpty) return const Center(child: Text('Aucune reservation recue.'));

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final b = items[i] as Map<String, dynamic>;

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
                    Text(
                      b['title'] as String,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${b['client_first_name'] ?? ''} ${b['client_last_name'] ?? ''} — ${b['email'] ?? ''}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${(b['check_in'] as String).split('T').first} → ${(b['check_out'] as String).split('T').first}',
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Chip(label: Text(b['status'] as String)),
                        const Spacer(),
                        Text(
                        PriceFormatter.dh(
                        _toNum(b['total_amount']),
                        ),
                          style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    if (b['status'] == 'pending') ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _respond(ref, b['id'] as String, 'reject'),
                              child: const Text('Refuser'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => _respond(ref, b['id'] as String, 'accept'),
                              child: const Text('Accepter'),
                            ),
                          ),
                        ],
                      ),
                    ],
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

class _CalendarTab extends ConsumerWidget {
  const _CalendarTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookings = ref.watch(agentBookingsProvider);
    final visits = ref.watch(agentVisitsProvider);

    return RefreshIndicator(
      color: AppColors.gold,
      onRefresh: () async {
        ref.invalidate(agentBookingsProvider);
        ref.invalidate(agentVisitsProvider);
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Calendrier agent',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          const _SectionTitle(icon: Icons.hotel, title: 'Réservations à suivre'),
          bookings.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator(color: AppColors.gold)),
            ),
            error: (e, _) => const Text('Erreur réservations'),
            data: (items) => items.isEmpty
                ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('Aucune réservation.'),
            )
                : Column(
              children: items
                  .map((e) => _AgentCalendarItem(
                item: e as Map<String, dynamic>,
                isVisit: false,
              ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 18),
          const _SectionTitle(icon: Icons.event_available, title: 'Demandes de visite'),
          visits.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator(color: AppColors.gold)),
            ),
            error: (e, _) => const Text('Erreur visites'),
            data: (items) => items.isEmpty
                ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('Aucune demande de visite.'),
            )
                : Column(
              children: items
                  .map((e) => _AgentCalendarItem(
                item: e as Map<String, dynamic>,
                isVisit: true,
              ))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.gold),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _AgentCalendarItem extends StatelessWidget {
  const _AgentCalendarItem({
    required this.item,
    required this.isVisit,
  });

  final Map<String, dynamic> item;
  final bool isVisit;

  @override
  Widget build(BuildContext context) {
    final date = isVisit ? item['requested_at'] : item['check_in'];
    final client = '${item['client_first_name'] ?? ''} ${item['client_last_name'] ?? ''}'.trim();

    return Card(
      child: ListTile(
        leading: Icon(
          isVisit ? Icons.event_available : Icons.hotel,
          color: AppColors.gold,
        ),
        title: Text('${item['title'] ?? 'Bien'}'),
        subtitle: Text(
          '${_short(date)} • ${client.isEmpty ? 'Client' : client}\n'
              '${item['status'] ?? ''}',
        ),
        isThreeLine: true,
        onTap: () => context.push('/property/${item['property_id']}'),
      ),
    );
  }

  String _short(dynamic d) {
    return d == null ? '—' : d.toString().replaceFirst('T', ' ').split('.').first;
  }
}