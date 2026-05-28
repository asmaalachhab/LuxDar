import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/widgets/property_card.dart';
import 'favorite_repository.dart';

class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});
  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends ConsumerState<FavoritesScreen> {
  String? _currentList;

  Future<void> _createList() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Nouvelle liste'),
        content: TextField(
          controller: controller, autofocus: true,
          decoration: const InputDecoration(hintText: 'Ex. Vacances 2026'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Creer'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    try {
      await ref.read(favoriteRepositoryProvider).createList(name);
      ref.invalidate(favoriteListsProvider);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erreur. Reessayez.')));
    }
  }

  Future<void> _deleteList(FavoriteList l) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Supprimer "${l.name}" ?'),
        content: const Text('Les biens favoris ne sont pas supprimes.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(context, true),
              child: const Text('Supprimer', style: TextStyle(color: AppColors.danger))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(favoriteRepositoryProvider).deleteList(l.id);
      if (_currentList == l.id) setState(() => _currentList = null);
      ref.invalidate(favoriteListsProvider);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Liste par defaut non supprimable.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final listsAsync = ref.watch(favoriteListsProvider);
    final favoritesAsync = ref.watch(myFavoritesProvider(_currentList));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Favoris'),
        actions: [
          IconButton(icon: const Icon(Icons.playlist_add), onPressed: _createList),
        ],
      ),
      body: Column(children: [
        // Sélecteur de listes
        SizedBox(
          height: 56,
          child: listsAsync.when(
            loading: () => const SizedBox(),
            error: (e, _) => Center(child: Text('Erreur listes: $e',
                style: const TextStyle(color: AppColors.gray500))),
            data: (lists) => ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: lists.length + 1,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                if (i == 0) {
                  final selected = _currentList == null;
                  return ChoiceChip(
                    label: const Text('Tout'),
                    selected: selected,
                    onSelected: (_) => setState(() => _currentList = null),
                  );
                }
                final l = lists[i - 1];
                final selected = _currentList == l.id;
                return GestureDetector(
                  onLongPress: l.isDefault ? null : () => _deleteList(l),
                  child: ChoiceChip(
                    avatar: l.isDefault ? const Icon(Icons.star, size: 14) : null,
                    label: Text('${l.name} (${l.itemsCount})'),
                    selected: selected,
                    onSelected: (_) => setState(() => _currentList = l.id),
                  ),
                );
              },
            ),
          ),
        ),
        Expanded(
          child: favoritesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
            error: (e, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.cloud_off, size: 64, color: AppColors.gray500),
                  const SizedBox(height: 12),
                  Text('Connectez-vous pour voir vos favoris.',
                    style: Theme.of(context).textTheme.bodyMedium,
                    textAlign: TextAlign.center),
                ]),
              ),
            ),
            data: (items) {
              if (items.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(Icons.favorite_border, size: 72, color: AppColors.gold),
                      const SizedBox(height: 16),
                      Text('Aucun favori pour le moment',
                        style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 8),
                      Text('Appuyez sur le coeur des biens pour les sauvegarder.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium),
                    ]),
                  ),
                );
              }
              return RefreshIndicator(
                color: AppColors.gold,
                onRefresh: () async {
                  ref.invalidate(myFavoritesProvider(_currentList));
                  ref.invalidate(favoriteIdsProvider);
                  ref.invalidate(favoriteListsProvider);
                },
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (_, i) => PropertyCard(
                    property: items[i],
                    wide: true,
                    onTap: () => context.push('/property/${items[i].id}'),
                  ),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}
