import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';

final myBookingsProvider = FutureProvider<List<dynamic>>((ref) async {
  try { final r = await ref.watch(apiClientProvider).dio.get('/bookings/me'); return r.data['data'] as List; } catch (_) { return []; }
});
final myFavoritesDashboardProvider = FutureProvider<List<dynamic>>((ref) async {
  try { final r = await ref.watch(apiClientProvider).dio.get('/favorites'); return r.data['data'] as List; } catch (_) { return []; }
});
final myThreadsDashboardProvider = FutureProvider<List<dynamic>>((ref) async {
  try { final r = await ref.watch(apiClientProvider).dio.get('/messages/threads'); return r.data['data'] as List; } catch (_) { return []; }
});
final myPaymentsDashboardProvider = FutureProvider<List<dynamic>>((ref) async {
  try { final r = await ref.watch(apiClientProvider).dio.get('/payments/me'); return r.data['data'] as List; } catch (_) { return []; }
});
final myVisitsProvider = FutureProvider<List<dynamic>>((ref) async {
  try { final r = await ref.watch(apiClientProvider).dio.get('/visits/me'); return r.data['data'] as List; } catch (_) { return []; }
});

class ClientDashboardScreen extends ConsumerWidget {
  const ClientDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mon espace'),
          bottom: const TabBar(
            isScrollable: true,
            indicatorColor: AppColors.gold,
            tabs: [
              Tab(icon: Icon(Icons.hotel), text: 'Réservations'),
              Tab(icon: Icon(Icons.favorite), text: 'Favoris'),
              Tab(icon: Icon(Icons.message), text: 'Messages'),
              Tab(icon: Icon(Icons.payments), text: 'Paiements'),
              Tab(icon: Icon(Icons.event_available), text: 'Visites'),
            ],
          ),
        ),
        body: const TabBarView(children: [
          _BookingsTab(),
          _FavoritesTab(),
          _MessagesTab(),
          _PaymentsTab(),
          _VisitsTab(),
        ]),
      ),
    );
  }
}

class _BookingsTab extends ConsumerWidget {
  const _BookingsTab();
  @override
  Widget build(BuildContext context, WidgetRef ref) => _asyncList(
    ref.watch(myBookingsProvider),
    () => ref.invalidate(myBookingsProvider),
    'Aucune réservation pour le moment',
    Icons.hotel,
    (e) => _BookingTile(b: e as Map<String, dynamic>),
  );
}

class _FavoritesTab extends ConsumerWidget {
  const _FavoritesTab();
  @override
  Widget build(BuildContext context, WidgetRef ref) => _asyncList(
    ref.watch(myFavoritesDashboardProvider),
    () => ref.invalidate(myFavoritesDashboardProvider),
    'Aucun favori pour le moment',
    Icons.favorite_border,
    (e) => _FavoriteTile(p: e as Map<String, dynamic>),
  );
}

class _MessagesTab extends ConsumerWidget {
  const _MessagesTab();
  @override
  Widget build(BuildContext context, WidgetRef ref) => _asyncList(
    ref.watch(myThreadsDashboardProvider),
    () => ref.invalidate(myThreadsDashboardProvider),
    'Aucun message pour le moment',
    Icons.message_outlined,
    (e) => _ThreadTile(t: e as Map<String, dynamic>),
  );
}

class _PaymentsTab extends ConsumerWidget {
  const _PaymentsTab();
  @override
  Widget build(BuildContext context, WidgetRef ref) => _asyncList(
    ref.watch(myPaymentsDashboardProvider),
    () => ref.invalidate(myPaymentsDashboardProvider),
    'Aucun paiement pour le moment',
    Icons.payments_outlined,
    (e) => _PaymentTile(p: e as Map<String, dynamic>),
  );
}

class _VisitsTab extends ConsumerWidget {
  const _VisitsTab();
  @override
  Widget build(BuildContext context, WidgetRef ref) => _asyncList(
    ref.watch(myVisitsProvider),
    () => ref.invalidate(myVisitsProvider),
    'Aucune demande de visite',
    Icons.event_available,
    (e) => _VisitTile(v: e as Map<String, dynamic>),
  );
}

Widget _asyncList(
  AsyncValue<List<dynamic>> data,
  VoidCallback refresh,
  String emptyMessage,
  IconData emptyIcon,
  Widget Function(dynamic) itemBuilder,
) {
  return RefreshIndicator(
    color: AppColors.gold,
    onRefresh: () async => refresh(),
    child: data.when(
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
      error: (e, _) => _empty('Connectez-vous pour voir cet espace.', Icons.cloud_off),
      data: (list) {
        if (list.isEmpty) return _empty(emptyMessage, emptyIcon);
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) => itemBuilder(list[i]),
        );
      },
    ),
  );
}

Widget _empty(String msg, IconData icon) => Center(
  child: Padding(
    padding: const EdgeInsets.all(32),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, size: 72, color: AppColors.gold),
      const SizedBox(height: 12),
      Text(msg, textAlign: TextAlign.center),
    ]),
  ),
);

class _BookingTile extends StatelessWidget {
  const _BookingTile({required this.b});
  final Map<String, dynamic> b;
  @override
  Widget build(BuildContext context) {
    final status = '${b['status']}';
    final color = {'confirmed': AppColors.success, 'pending': AppColors.warning, 'cancelled': AppColors.gray500, 'completed': AppColors.gold}[status] ?? AppColors.gray500;
    return _ImageCard(
      imageUrl: b['cover_url'] as String?,
      onTap: () => context.push('/property/${b['property_id']}'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${b['title'] ?? 'Bien'}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text('${b['city'] ?? ''}', style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 6),
        Text('${_short(b['check_in'])} → ${_short(b['check_out'])}', style: const TextStyle(fontSize: 12)),
        const SizedBox(height: 6),
        Row(children: [
          Chip(label: Text(_statusLabel(status), style: TextStyle(color: color, fontSize: 11)), visualDensity: VisualDensity.compact),
          const Spacer(),
          Text(PriceFormatter.dh((b['total_amount'] as num?) ?? 0), style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700)),
        ]),
      ]),
    );
  }
}

class _FavoriteTile extends StatelessWidget {
  const _FavoriteTile({required this.p});
  final Map<String, dynamic> p;
  @override
  Widget build(BuildContext context) => _ImageCard(
    imageUrl: p['cover_url'] as String?,
    onTap: () => context.push('/property/${p['id']}'),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('${p['title'] ?? 'Bien'}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 4),
      Text('${p['city'] ?? ''} • ${p['neighborhood'] ?? ''}', style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 6),
      Text(PriceFormatter.forTransaction((p['price'] as num?) ?? 0, '${p['transaction_type'] ?? 'short_rental'}'), style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700)),
    ]),
  );
}

class _ThreadTile extends StatelessWidget {
  const _ThreadTile({required this.t});
  final Map<String, dynamic> t;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: const CircleAvatar(backgroundColor: AppColors.gold, child: Icon(Icons.person, color: AppColors.black)),
      title: Text('${t['peer_first_name'] ?? ''} ${t['peer_last_name'] ?? ''}'.trim().isEmpty ? 'Conversation' : '${t['peer_first_name'] ?? ''} ${t['peer_last_name'] ?? ''}'.trim()),
      subtitle: Text('${t['property_title'] ?? ''}\n${t['last_message'] ?? 'Aucun message'}'),
      isThreeLine: true,
      trailing: ((t['unread'] as num?) ?? 0) > 0 ? CircleAvatar(radius: 12, backgroundColor: AppColors.danger, child: Text('${t['unread']}', style: const TextStyle(color: Colors.white, fontSize: 11))) : null,
      onTap: () => context.push('/chat/${t['id']}'),
    ),
  );
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({required this.p});
  final Map<String, dynamic> p;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: const Icon(Icons.payments, color: AppColors.gold),
      title: Text(PriceFormatter.dh((p['amount'] as num?) ?? 0)),
      subtitle: Text('${p['property_title'] ?? 'Réservation'} • ${p['provider'] ?? 'mock'}\n${p['status'] ?? ''}'),
      isThreeLine: true,
      trailing: p['invoice_url'] != null ? const Icon(Icons.receipt_long, color: AppColors.success) : null,
      onTap: () => p['booking_id'] != null ? context.push('/booking/${p['booking_id']}/pay', extra: {'amount': p['amount']}) : null,
    ),
  );
}

class _VisitTile extends StatelessWidget {
  const _VisitTile({required this.v});
  final Map<String, dynamic> v;
  @override
  Widget build(BuildContext context) => _ImageCard(
    imageUrl: v['cover_url'] as String?,
    onTap: () => context.push('/property/${v['property_id']}'),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('${v['title'] ?? 'Bien'}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 4),
      Text('${v['city'] ?? ''}', style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 6),
      Text(_short(v['requested_at']), style: const TextStyle(fontSize: 12)),
      const SizedBox(height: 6),
      Chip(label: Text('${v['status'] ?? ''}'), visualDensity: VisualDensity.compact),
    ]),
  );
}

class _ImageCard extends StatelessWidget {
  const _ImageCard({this.imageUrl, required this.child, required this.onTap});
  final String? imageUrl;
  final Widget child;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(16),
    onTap: onTap,
    child: Container(
      decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.gold.withValues(alpha: 0.15))),
      clipBehavior: Clip.antiAlias,
      child: Row(children: [
        if (imageUrl != null) CachedNetworkImage(imageUrl: imageUrl!, width: 110, height: 110, fit: BoxFit.cover, errorWidget: (_, __, ___) => Container(width: 110, height: 110, color: AppColors.gray200)),
        Expanded(child: Padding(padding: const EdgeInsets.all(12), child: child)),
      ]),
    ),
  );
}

String _short(dynamic d) => d == null ? '—' : d.toString().replaceFirst('T', ' ').split('.').first;
String _statusLabel(String s) => {'confirmed': 'Confirmée', 'pending': 'En attente', 'cancelled': 'Annulée', 'completed': 'Terminée', 'rejected': 'Refusée'}[s] ?? s;
