import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import 'review_repository.dart';
import 'write_review_sheet.dart';

class ReviewsSection extends ConsumerWidget {
  const ReviewsSection({super.key, required this.propertyId});
  final String propertyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(propertyReviewsProvider(propertyId));
    return reviewsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: CircularProgressIndicator(color: AppColors.gold)),
      ),
      error: (e, _) => const SizedBox.shrink(),
      data: (reviews) {
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('Avis (${reviews.length})',
              style: Theme.of(context).textTheme.titleLarge)),
            TextButton.icon(
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Laisser un avis'),
              onPressed: () async {
                final ok = await WriteReviewSheet.show(context, propertyId);
                if (ok == true) ref.invalidate(propertyReviewsProvider(propertyId));
              },
            ),
          ]),
          const SizedBox(height: 8),
          if (reviews.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text('Soyez le premier a laisser un avis sur ce bien.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.gray500)),
            )
          else
            ...reviews.take(5).map((r) => _ReviewTile(r: r)),
        ]);
      },
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.r});
  final Review r;
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
            backgroundColor: AppColors.gold.withValues(alpha: 0.2),
            radius: 18,
            backgroundImage: r.avatarUrl != null
                ? CachedNetworkImageProvider(r.avatarUrl!) : null,
            child: r.avatarUrl == null
                ? Text(r.author.isNotEmpty ? r.author[0].toUpperCase() : '?',
                    style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700))
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.author, style: const TextStyle(fontWeight: FontWeight.w600)),
            Row(children: [
              for (int i = 0; i < 5; i++)
                Icon(i < r.rating ? Icons.star : Icons.star_border,
                    size: 14, color: AppColors.gold),
              const SizedBox(width: 6),
              Text(r.rating.toStringAsFixed(1),
                style: Theme.of(context).textTheme.bodySmall),
            ]),
          ])),
          Text(_relative(r.createdAt),
            style: Theme.of(context).textTheme.bodySmall),
        ]),
        if (r.comment != null && r.comment!.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(r.comment!, style: Theme.of(context).textTheme.bodyMedium),
        ],
        if (r.reply != null && r.reply!.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: AppColors.gold, width: 2)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Reponse de l\'agent', style: TextStyle(
                fontSize: 12, color: AppColors.gold, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(r.reply!, style: Theme.of(context).textTheme.bodyMedium),
            ]),
          ),
        ],
      ]),
    );
  }

  String _relative(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inDays >= 30) return 'il y a ${(diff.inDays / 30).floor()} mois';
    if (diff.inDays >= 1) return 'il y a ${diff.inDays} j';
    if (diff.inHours >= 1) return 'il y a ${diff.inHours} h';
    return 'a l\'instant';
  }
}
