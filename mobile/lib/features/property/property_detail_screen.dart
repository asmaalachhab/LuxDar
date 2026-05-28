import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/favorite_button.dart';
import '../analytics/analytics_repository.dart';
import '../reviews/reviews_section.dart';
import 'property_repository.dart';

class PropertyDetailScreen extends ConsumerStatefulWidget {
  const PropertyDetailScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<PropertyDetailScreen> createState() =>
      _PropertyDetailScreenState();
}

class _PropertyDetailScreenState extends ConsumerState<PropertyDetailScreen> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = ref.read(propertyRepositoryProvider).detail(widget.id);

    Future.microtask(() async {
      try {
        await ref
            .read(analyticsRepositoryProvider)
            .trackPropertyView(widget.id);
      } catch (_) {}
    });
  }

  num _toNum(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value;
    return num.tryParse(value.toString()) ?? 0;
  }

  String _toString(dynamic value, {String fallback = ''}) {
    if (value == null) return fallback;
    return value.toString();
  }

  List<Map<String, dynamic>> _toMapList(dynamic value) {
    if (value is List) {
      return value
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return <Map<String, dynamic>>[];
  }

  Map<String, dynamic>? _toMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  String _transactionLabel(String type) {
    if (type == 'sale') return 'Vente';
    if (type == 'long_rental') return 'Longue durée';
    return 'Courte durée';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (_, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            ),
          );
        }

        if (snap.hasError || snap.data == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Bien introuvable.')),
          );
        }

        final p = snap.data!;
        final images = _toMapList(p['images']);
        final features = _toMapList(p['features']);
        final agent = _toMap(p['agent']);
        final transactionType = _toString(p['transaction_type']);
        final propertyType = _toString(p['property_type']);
        final price = PriceFormatter.forTransaction(
          _toNum(p['price']),
          transactionType,
        );
        final isShort = transactionType == 'short_rental';

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 320,
                backgroundColor: AppColors.black,
                foregroundColor: AppColors.cream,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => context.pop(),
                ),
                actions: [
                  const IconButton(
                    onPressed: null,
                    icon: Icon(Icons.share_outlined, color: AppColors.cream),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FavoriteButton(propertyId: widget.id, size: 22),
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: images.isEmpty
                      ? Container(color: AppColors.gray800)
                      : PageView.builder(
                    itemCount: images.length,
                    itemBuilder: (_, i) {
                      final url = _toString(images[i]['url']);
                      if (url.isEmpty) {
                        return Container(color: AppColors.gray800);
                      }
                      return CachedNetworkImage(
                        imageUrl: url,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) =>
                            Container(color: AppColors.gray800),
                      );
                    },
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    Row(
                      children: [
                        if (p['is_luxury'] == true ||
                            p['is_luxury'].toString() == 'true')
                          Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.black,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppColors.gold),
                            ),
                            child: const Text(
                              'LUXE',
                              style: TextStyle(
                                color: AppColors.gold,
                                fontSize: 10,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        Chip(label: Text(_transactionLabel(transactionType))),
                        const SizedBox(width: 8),
                        Chip(label: Text(propertyType)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _toString(p['title'], fallback: 'Bien immobilier'),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 16,
                          color: AppColors.gray500,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${_toString(p['neighborhood'])}, ${_toString(p['city'])}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _stat(Icons.bed_outlined,
                              '${_toString(p['bedrooms'], fallback: '0')} ch'),
                          _stat(Icons.bathtub_outlined,
                              '${_toString(p['bathrooms'], fallback: '0')} sdb'),
                          _stat(Icons.straighten,
                              '${_toString(p['surface_m2'], fallback: '0')} m²'),
                          _stat(Icons.layers_outlined,
                              '${_toString(p['rooms'], fallback: '0')} pcs'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Description',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _toString(p['description']),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    if (features.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      Text(
                        'Équipements',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: features.map((f) {
                          return Chip(
                            avatar: const Icon(
                              Icons.check_circle_outline,
                              size: 16,
                              color: AppColors.gold,
                            ),
                            label: Text(_toString(f['label'])),
                          );
                        }).toList(),
                      ),
                    ],
                    if (agent != null) ...[
                      const SizedBox(height: 28),
                      Text(
                        'Agent',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.gold.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 28,
                              backgroundColor:
                              AppColors.gold.withValues(alpha: 0.2),
                              child: Text(
                                _toString(agent['first_name'],
                                    fallback: '?')
                                    .characters
                                    .first,
                                style: const TextStyle(
                                  color: AppColors.gold,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 22,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${_toString(agent['first_name'])} ${_toString(agent['last_name'])}',
                                    style:
                                    Theme.of(context).textTheme.titleMedium,
                                  ),
                                  Text(
                                    _toString(agent['agency_name']),
                                    style:
                                    Theme.of(context).textTheme.bodySmall,
                                  ),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.star,
                                        size: 14,
                                        color: AppColors.gold,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${_toString(agent['rating'], fallback: '0')} (${_toString(agent['total_reviews'], fallback: '0')} avis)',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 28),
                    ReviewsSection(propertyId: widget.id),
                    const SizedBox(height: 100),
                  ]),
                ),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Prix',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                          price,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.gold,
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 10),

                  Flexible(
                    child: ElevatedButton.icon(
                      onPressed: () => isShort
                          ? context.push('/property/${widget.id}/book')
                          : context.push('/property/${widget.id}/visit'),
                      icon: Icon(
                        isShort
                            ? Icons.event_available
                            : Icons.calendar_today_outlined,
                      ),
                      label: Text(
                        isShort ? 'Réserver' : 'Visite',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _stat(IconData icon, String text) {
    return Column(
      children: [
        Icon(icon, color: AppColors.gold),
        const SizedBox(height: 4),
        Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}