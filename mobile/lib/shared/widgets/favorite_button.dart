import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../features/favorites/favorite_repository.dart';

/// Bouton coeur reactif : lit l'etat depuis favoriteIdsProvider et toggle.
class FavoriteButton extends ConsumerStatefulWidget {
  const FavoriteButton({
    super.key,
    required this.propertyId,
    this.size = 22,
    this.background = const Color(0x59000000),
    this.onColor = AppColors.gold,
    this.offColor = AppColors.cream,
  });
  final String propertyId;
  final double size;
  final Color background;
  final Color onColor;
  final Color offColor;

  @override
  ConsumerState<FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends ConsumerState<FavoriteButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ac = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 220),
  );
  bool? _local;

  Future<void> _toggle() async {
    final ids = ref.read(favoriteIdsProvider).valueOrNull ?? <String>{};
    final cur = _local ?? ids.contains(widget.propertyId);
    setState(() => _local = !cur);
    _ac.forward(from: 0);
    try {
      final newState = await ref.read(favoriteRepositoryProvider)
          .toggle(propertyId: widget.propertyId);
      // Recharge l'état serveur
      ref.invalidate(favoriteIdsProvider);
      ref.invalidate(favoriteListsProvider);
      ref.invalidate(myFavoritesProvider);
      if (mounted) setState(() => _local = newState);
    } catch (_) {
      // revert
      if (mounted) {
        setState(() => _local = cur);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Connectez-vous pour utiliser les favoris.')));
      }
    }
  }

  @override
  void dispose() { _ac.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final ids = ref.watch(favoriteIdsProvider).valueOrNull ?? <String>{};
    final active = _local ?? ids.contains(widget.propertyId);
    return ScaleTransition(
      scale: Tween<double>(begin: 1.0, end: 1.3).chain(CurveTween(
        curve: Curves.easeOutBack)).animate(_ac),
      child: GestureDetector(
        onTap: _toggle,
        child: Container(
          width: widget.size + 16, height: widget.size + 16,
          decoration: BoxDecoration(color: widget.background, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: Icon(
            active ? Icons.favorite : Icons.favorite_border,
            color: active ? widget.onColor : widget.offColor,
            size: widget.size,
          ),
        ),
      ),
    );
  }
}
