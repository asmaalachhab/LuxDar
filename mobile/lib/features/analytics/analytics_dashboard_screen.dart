import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import 'analytics_repository.dart';

final analyticsDashboardProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  return ref.watch(analyticsRepositoryProvider).dashboard();
});

class AnalyticsDashboardScreen extends ConsumerWidget {
  const AnalyticsDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(analyticsDashboardProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Analytics LuxDar')),
      body: RefreshIndicator(
        color: AppColors.gold,
        onRefresh: () async => ref.invalidate(analyticsDashboardProvider),
        child: data.when(
          loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
          error: (e, _) => ListView(
            padding: const EdgeInsets.all(24),
            children: const [
              Icon(Icons.lock_outline, size: 44, color: AppColors.gray500),
              SizedBox(height: 12),
              Text('Analytics réservés aux administrateurs et agents.', textAlign: TextAlign.center),
            ],
          ),
          data: (d) => _AnalyticsContent(data: d),
        ),
      ),
    );
  }
}

class _AnalyticsContent extends StatelessWidget {
  const _AnalyticsContent({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final overview = Map<String, dynamic>.from(data['overview'] as Map? ?? {});
    final trends = List<Map<String, dynamic>>.from((data['trends'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)));
    final top = List<Map<String, dynamic>>.from((data['topProperties'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)));
    final cities = List<Map<String, dynamic>>.from((data['cityStats'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)));
    final heatmap = List<Map<String, dynamic>>.from((data['heatmap'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(spacing: 12, runSpacing: 12, children: [
          _MetricCard(label: 'Biens', value: '${overview['total_properties'] ?? 0}', icon: Icons.home_work_outlined),
          _MetricCard(label: 'Vues', value: '${overview['total_views'] ?? 0}', icon: Icons.visibility_outlined),
          _MetricCard(label: 'Favoris', value: '${overview['total_favorites'] ?? 0}', icon: Icons.favorite_border),
          _MetricCard(label: 'Réservations', value: '${overview['total_bookings'] ?? 0}', icon: Icons.hotel_outlined),
          _MetricCard(label: 'Visites', value: '${overview['visit_requests'] ?? 0}', icon: Icons.event_available_outlined),
          _MetricCard(label: 'Revenus', value: PriceFormatter.dh(_num(overview['booking_revenue'])), icon: Icons.payments_outlined, wide: true),
        ]),
        const SizedBox(height: 18),
        _SectionCard(
          title: 'Tendances 30 jours',
          subtitle: 'Vues, réservations et revenus',
          child: SizedBox(height: 180, child: _TrendChart(items: trends)),
        ),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'Heatmap activité',
          subtitle: 'Intensité par bien géolocalisé',
          child: _HeatmapList(items: heatmap),
        ),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'Top biens',
          subtitle: 'Classement par revenus, réservations et vues',
          child: _TopProperties(items: top),
        ),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'Statistiques par ville',
          subtitle: 'Marchés les plus actifs',
          child: _CityStats(items: cities),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value, required this.icon, this.wide = false});
  final String label;
  final String value;
  final IconData icon;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: wide ? 322 : 155,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.gold.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.gold.withValues(alpha: 0.24)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: AppColors.gold),
          const SizedBox(height: 10),
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          Text(label, style: const TextStyle(color: AppColors.gray500, fontSize: 12)),
        ]),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.subtitle, required this.child});
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.18)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        const SizedBox(height: 3),
        Text(subtitle, style: const TextStyle(color: AppColors.gray500, fontSize: 12)),
        const SizedBox(height: 14),
        child,
      ]),
    );
  }
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.items});
  final List<Map<String, dynamic>> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const Center(child: Text('Pas encore de tendances.'));
    final maxValue = items.fold<double>(1, (m, e) => math.max(m, _num(e['views']) + _num(e['bookings']) * 5));
    return CustomPaint(
      painter: _TrendPainter(items: items, maxValue: maxValue),
      child: const SizedBox.expand(),
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({required this.items, required this.maxValue});
  final List<Map<String, dynamic>> items;
  final double maxValue;

  @override
  void paint(Canvas canvas, Size size) {
    final axis = Paint()..color = AppColors.gray300..strokeWidth = 1;
    final line = Paint()..color = AppColors.gold..strokeWidth = 3..style = PaintingStyle.stroke;
    final fill = Paint()..color = AppColors.gold.withValues(alpha: 0.14)..style = PaintingStyle.fill;
    final booking = Paint()..color = AppColors.info.withValues(alpha: 0.75)..style = PaintingStyle.fill;
    canvas.drawLine(Offset(0, size.height - 18), Offset(size.width, size.height - 18), axis);
    final path = Path();
    final fillPath = Path();
    for (var i = 0; i < items.length; i++) {
      final x = items.length == 1 ? 0.0 : (i / (items.length - 1)) * size.width;
      final raw = _num(items[i]['views']) + _num(items[i]['bookings']) * 5;
      final y = (size.height - 24) - (raw / maxValue) * (size.height - 34);
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height - 18);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
      final b = _num(items[i]['bookings']);
      final barH = (b / math.max(1, maxValue / 5)) * (size.height - 34);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x - 2, size.height - 18 - barH, 4, barH), const Radius.circular(3)),
        booking,
      );
    }
    fillPath.lineTo(size.width, size.height - 18);
    fillPath.close();
    canvas.drawPath(fillPath, fill);
    canvas.drawPath(path, line);
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) => oldDelegate.items != items;
}

class _HeatmapList extends StatelessWidget {
  const _HeatmapList({required this.items});
  final List<Map<String, dynamic>> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const Text('Aucun bien géolocalisé pour la heatmap.');
    final maxIntensity = items.fold<double>(1, (m, e) => math.max(m, _num(e['intensity'])));
    return Column(children: items.take(8).map((e) {
      final ratio = (_num(e['intensity']) / maxIntensity).clamp(0.08, 1.0);
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          Container(
            width: 18 + 34 * ratio,
            height: 18 + 34 * ratio,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.gold.withValues(alpha: 0.18 + 0.55 * ratio),
              border: Border.all(color: AppColors.gold),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${e['title'] ?? 'Bien'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text('${e['city'] ?? 'Ville'} · vues ${e['views'] ?? 0} · favoris ${e['favorites'] ?? 0}', style: const TextStyle(color: AppColors.gray500, fontSize: 12)),
          ])),
          Text('${e['intensity'] ?? 0}', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.gold)),
        ]),
      );
    }).toList());
  }
}

class _TopProperties extends StatelessWidget {
  const _TopProperties({required this.items});
  final List<Map<String, dynamic>> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const Text('Aucune performance disponible.');
    return Column(children: items.take(8).map((p) {
      return ListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        leading: const CircleAvatar(backgroundColor: AppColors.black, foregroundColor: AppColors.gold, child: Icon(Icons.home_work_outlined)),
        title: Text('${p['title'] ?? 'Bien'}', maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('Vues ${p['views'] ?? 0} · Fav ${p['favorites'] ?? 0} · Rés ${p['bookings'] ?? 0}'),
        trailing: Text(PriceFormatter.dh(_num(p['revenue'])), style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700)),
      );
    }).toList());
  }
}

class _CityStats extends StatelessWidget {
  const _CityStats({required this.items});
  final List<Map<String, dynamic>> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const Text('Aucune ville disponible.');
    final maxViews = items.fold<double>(1, (m, e) => math.max(m, _num(e['views'])));
    return Column(children: items.take(8).map((c) {
      final ratio = (_num(c['views']) / maxViews).clamp(0.04, 1.0);
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('${c['city'] ?? '—'}', style: const TextStyle(fontWeight: FontWeight.w600))),
            Text('${c['bookings'] ?? 0} réservations', style: const TextStyle(color: AppColors.gray500, fontSize: 12)),
          ]),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(value: ratio, minHeight: 8, color: AppColors.gold, backgroundColor: AppColors.gold.withValues(alpha: 0.13)),
          ),
        ]),
      );
    }).toList());
  }
}

double _num(dynamic v) {
  if (v is num) return v.toDouble();
  return double.tryParse('$v') ?? 0;
}
