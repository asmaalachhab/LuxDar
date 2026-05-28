import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../features/auth/auth_controller.dart';
import '../../shared/widgets/property_card.dart';
import '../property/property_repository.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const _categories = [
    ('apartment', Icons.apartment, 'Appartements'),
    ('villa', Icons.villa, 'Villas'),
    ('house', Icons.home, 'Maisons'),
    ('riad', Icons.castle, 'Riads'),
    ('studio', Icons.bed, 'Studios'),
    ('land', Icons.terrain, 'Terrains'),
    ('commercial', Icons.storefront, 'Commerces'),
    ('office', Icons.business_center, 'Bureaux'),
  ];

  static int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? 0;
  }

  static String _toString(dynamic value, {String fallback = ''}) {
    if (value == null) return fallback;
    return value.toString();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final featured = ref.watch(featuredPropertiesProvider);
    final popular = ref.watch(popularPropertiesProvider);
    final recent = ref.watch(recentPropertiesProvider);
    final cities = ref.watch(popularCitiesProvider);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.gold,
          onRefresh: () async {
            ref.invalidate(featuredPropertiesProvider);
            ref.invalidate(popularPropertiesProvider);
            ref.invalidate(recentPropertiesProvider);
            ref.invalidate(popularCitiesProvider);
          },
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bonjour ${user?.firstName ?? ''} 👋',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Trouvons votre prochain ',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          Text(
                            'chez-vous d\'exception',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                              color: AppColors.gold,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: AppColors.gold.withValues(alpha: 0.15),
                      backgroundImage: user?.avatarUrl != null
                          ? CachedNetworkImageProvider(user!.avatarUrl!)
                          : null,
                      child: user?.avatarUrl == null
                          ? const Icon(Icons.person, color: AppColors.gold)
                          : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: GestureDetector(
                  onTap: () => context.go('/search'),
                  child: AbsorbPointer(
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: 'Ville, quartier, type de bien…',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: Container(
                          margin: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.gold,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.tune, color: AppColors.black),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              _SectionHeader(
                title: 'Catégories',
                onSeeAll: () => context.go('/search'),
              ),
              SizedBox(
                height: 96,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: _categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) {
                    final c = _categories[i];
                    return _CategoryChip(
                      icon: c.$2,
                      label: c.$3,
                      onTap: () => context.go('/search'),
                    );
                  },
                ),
              ),
              const SizedBox(height: 22),
              _SectionHeader(title: 'À la une', subtitle: 'Sélection LuxDar'),
              SizedBox(
                height: 400,
                child: featured.when(
                  loading: () => _loadingRow(),
                  error: (e, _) => _errorRow(),
                  data: (list) => ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 14),
                    itemBuilder: (_, i) => PropertyCard(
                      property: list[i],
                      onTap: () => context.push('/property/${list[i].id}'),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              _SectionHeader(title: 'Populaires'),
              SizedBox(
                height: 400,
                child: popular.when(
                  loading: () => _loadingRow(),
                  error: (e, _) => _errorRow(),
                  data: (list) => ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 14),
                    itemBuilder: (_, i) => PropertyCard(
                      property: list[i],
                      onTap: () => context.push('/property/${list[i].id}'),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              _SectionHeader(title: 'Destinations populaires'),
              SizedBox(
                height: 130,
                child: cities.when(
                  loading: () => _loadingRow(),
                  error: (e, _) => _errorRow(),
                  data: (list) => ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, i) {
                      final c = list[i];

                      return _CityCard(
                        name: _toString(c['name'], fallback: 'Ville'),
                        coverUrl: c['cover_url']?.toString(),
                        count: _toInt(c['properties_count']),
                        onTap: () => context.go('/search'),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 22),
              _SectionHeader(title: 'Nouveautés'),
              recent.when(
                loading: () => SizedBox(height: 200, child: _loadingRow()),
                error: (e, _) => _errorRow(),
                data: (list) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: list.take(4).map((p) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: PropertyCard(
                          property: p,
                          wide: true,
                          onTap: () => context.push('/property/${p.id}'),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _loadingRow() =>
      const Center(child: CircularProgressIndicator(color: AppColors.gold));

  Widget _errorRow() => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 20),
    child: Text(
      'Impossible de charger les données. Vérifiez le backend.',
      style: TextStyle(color: AppColors.gray500),
    ),
  );
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.subtitle,
    this.onSeeAll,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 12, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                if (subtitle != null)
                  Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          if (onSeeAll != null)
            TextButton(onPressed: onSeeAll, child: const Text('Voir tout')),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.icon,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
            ),
            child: Icon(icon, color: AppColors.gold),
          ),
          const SizedBox(height: 6),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _CityCard extends StatelessWidget {
  const _CityCard({
    required this.name,
    this.coverUrl,
    required this.count,
    this.onTap,
  });

  final String name;
  final String? coverUrl;
  final int count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final imageUrl = coverUrl?.isNotEmpty == true
        ? coverUrl!
        : 'https://picsum.photos/300';

    return SizedBox(
      width: 180,
      child: Material(
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) =>
                    Container(color: AppColors.gray800),
              ),
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xCC0B0B0D)],
                    stops: [0.4, 1.0],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        color: AppColors.cream,
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                      ),
                    ),
                    Text(
                      '$count biens',
                      style: const TextStyle(
                        color: AppColors.gold,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}