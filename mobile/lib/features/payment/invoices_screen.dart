import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import 'payment_repository.dart';

class InvoicesScreen extends ConsumerWidget {
  const InvoicesScreen({super.key});

  String _baseHost() {
    // /api/v1 -> retire pour servir /uploads
    return AppConstants.apiBaseUrl.replaceAll('/api/v1', '');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoices = ref.watch(myInvoicesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Mes factures')),
      body: RefreshIndicator(
        color: AppColors.gold,
        onRefresh: () async => ref.invalidate(myInvoicesProvider),
        child: invoices.when(
          loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
          error: (e, _) => const Center(child: Text('Connectez-vous')),
          data: (items) {
            if (items.isEmpty) {
              return const Center(child: Padding(
                padding: EdgeInsets.all(32),
                child: Text('Aucune facture pour le moment.', textAlign: TextAlign.center)));
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final inv = items[i] as Map<String, dynamic>;
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.gold.withValues(alpha: 0.15)),
                  ),
                  child: Row(children: [
                    const Icon(Icons.picture_as_pdf, color: AppColors.gold, size: 32),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(inv['number'] as String,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(inv['property_title'] as String? ?? 'Facture LuxDar',
                        style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 4),
                      Text(PriceFormatter.dh((inv['amount'] as num).toDouble()),
                        style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700)),
                    ])),
                    IconButton(
                      icon: const Icon(Icons.download_outlined),
                      onPressed: () async {
                        final url = '${_baseHost()}${inv['pdf_url']}';
                        if (!await launchUrl(Uri.parse(url),
                            mode: LaunchMode.externalApplication)) {
                          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Impossible d\'ouvrir le PDF.')));
                        }
                      },
                    ),
                  ]),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
