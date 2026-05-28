import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../models/property.dart';
import 'favorite_button.dart';

class PropertyCard extends StatelessWidget {
  const PropertyCard({super.key, required this.property, this.onTap, this.wide = false});
  final PropertyListItem property;
  final VoidCallback? onTap;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final width = wide ? double.infinity : 260.0;
    return SizedBox(
      width: width,
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(children: [
                AspectRatio(
                  aspectRatio: wide ? 16 / 10 : 4 / 3,
                  child: property.coverUrl == null
                      ? Container(color: AppColors.gray200)
                      : CachedNetworkImage(
                          imageUrl: property.coverUrl!,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(color: AppColors.gray200),
                          errorWidget: (_, __, ___) => Container(color: AppColors.gray200,
                            child: const Icon(Icons.image_not_supported, color: AppColors.gray500)),
                        ),
                ),
                if (property.isLuxury)
                  Positioned(
                    top: 12, left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.black,
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: AppColors.gold, width: 1),
                      ),
                      child: const Text('LUXE',
                        style: TextStyle(
                          color: AppColors.gold, fontWeight: FontWeight.w700,
                          letterSpacing: 1.2, fontSize: 10,
                        )),
                    ),
                  ),
                Positioned(
                  top: 8, right: 8,
                  child: FavoriteButton(propertyId: property.id),
                ),
              ]),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      PriceFormatter.forTransaction(property.price, property.transactionType),
                      style: theme.textTheme.titleLarge?.copyWith(color: AppColors.gold, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      property.title,
                      maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Row(children: [
                      const Icon(Icons.location_on_outlined, size: 14, color: AppColors.gray500),
                      const SizedBox(width: 4),
                      Expanded(child: Text(
                        '${property.neighborhood ?? ''}${property.neighborhood != null ? ', ' : ''}${property.city ?? ''}',
                        style: theme.textTheme.bodySmall,
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                      )),
                    ]),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 14, runSpacing: 4,
                      children: [
                        if ((property.bedrooms ?? 0) > 0)
                          _meta(Icons.bed_outlined, '${property.bedrooms} ch'),
                        if ((property.bathrooms ?? 0) > 0)
                          _meta(Icons.bathtub_outlined, '${property.bathrooms} sdb'),
                        if (property.surfaceM2 != null)
                          _meta(Icons.straighten, '${property.surfaceM2} m²'),
                      ],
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

  Widget _meta(IconData icon, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 14, color: AppColors.gray500),
    const SizedBox(width: 4),
    Text(label, style: const TextStyle(fontSize: 12, color: AppColors.gray500)),
  ]);
}
