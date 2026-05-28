import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import 'contract_repository.dart';

class ContractsScreen extends ConsumerWidget {
  const ContractsScreen({super.key});

  Future<void> _open(BuildContext context, String? url) async {
    if (url == null || url.isEmpty) return;
    final full = AppConstants.apiBaseUrl.replaceAll('/api/v1', '') + url;
    final ok = await launchUrl(Uri.parse(full), mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d ouvrir le document.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contracts = ref.watch(myContractsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Contrats & signatures')),
      body: RefreshIndicator(
        color: AppColors.gold,
        onRefresh: () async => ref.invalidate(myContractsProvider),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.draw_outlined, color: AppColors.gold),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Les contrats signes contiennent une empreinte electronique et un QR code de verification.',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            contracts.when(
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
              error: (e, _) => Text('Erreur : $e'),
              data: (items) {
                if (items.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.only(top: 24),
                    child: Text('Aucun contrat signe pour le moment.'),
                  );
                }
                return Column(
                  children: items.map((raw) {
                    final c = Map<String, dynamic>.from(raw as Map);
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.picture_as_pdf, color: AppColors.gold),
                        title: Text('Contrat ${c['related_type'] ?? ''}'),
                        subtitle: Text('Code : ${c['verification_code'] ?? '-'}'),
                        trailing: Wrap(spacing: 4, children: [
                          IconButton(
                            tooltip: 'PDF',
                            icon: const Icon(Icons.open_in_new),
                            onPressed: () => _open(context, c['url'] as String?),
                          ),
                          IconButton(
                            tooltip: 'QR',
                            icon: const Icon(Icons.qr_code_2),
                            onPressed: () => _open(context, c['qr_url'] as String?),
                          ),
                        ]),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
