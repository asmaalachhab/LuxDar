import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import 'document_repository.dart';

class KycScreen extends ConsumerStatefulWidget {
  const KycScreen({super.key});
  @override
  ConsumerState<KycScreen> createState() => _KycScreenState();
}

class _KycScreenState extends ConsumerState<KycScreen> {
  bool _uploading = false;

  static const _kinds = [
    ('cin', 'Carte d\'identite nationale', Icons.badge),
    ('passport', 'Passeport', Icons.book),
    ('income', 'Justificatif de revenu', Icons.work),
    ('title', 'Titre de propriete', Icons.home),
    ('other', 'Autre document', Icons.insert_drive_file),
  ];

  Future<void> _pickAndUpload(String kind) async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
    );
    if (res == null || res.files.isEmpty) return;
    final f = res.files.first;
    if (f.path == null) return;
    setState(() => _uploading = true);
    try {
      await ref.read(documentRepositoryProvider).upload(
        kind: kind, filePath: f.path!, fileName: f.name);
      if (!mounted) return;
      ref.invalidate(myDocumentsProvider);
      ref.invalidate(kycStatusProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Document televerse avec succes.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().contains('400')
            ? 'Format non supporte (JPEG/PNG/PDF, max 10 Mo).'
            : 'Erreur de televersement.')));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _open(String url) async {
    final full = AppConstants.apiBaseUrl.replaceAll('/api/v1', '') + url;
    if (!await launchUrl(Uri.parse(full), mode: LaunchMode.externalApplication)) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d\'ouvrir le document.')));
    }
  }

  Future<void> _submitKyc() async {
    try {
      await ref.read(documentRepositoryProvider).submitKyc();
      ref.invalidate(kycStatusProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dossier KYC soumis avec succes.')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ajoutez une CIN ou un passeport avant de soumettre.')),
        );
      }
    }
  }

  Future<void> _delete(String id) async {
    try {
      await ref.read(documentRepositoryProvider).delete(id);
      ref.invalidate(myDocumentsProvider);
      ref.invalidate(kycStatusProvider);
    } catch (_) {}
  }

  String _labelFor(String kind) =>
      _kinds.firstWhere((k) => k.$1 == kind, orElse: () => ('other', kind, Icons.insert_drive_file)).$2;

  IconData _iconFor(String kind) =>
      _kinds.firstWhere((k) => k.$1 == kind, orElse: () => ('other', kind, Icons.insert_drive_file)).$3;

  @override
  Widget build(BuildContext context) {
    final docs = ref.watch(myDocumentsProvider);
    final kyc = ref.watch(kycStatusProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Verification KYC')),
      body: RefreshIndicator(
        color: AppColors.gold,
        onRefresh: () async {
          ref.invalidate(myDocumentsProvider);
          ref.invalidate(kycStatusProvider);
        },
        child: ListView(padding: const EdgeInsets.all(16), children: [
          // Bandeau statut
          kyc.when(
            loading: () => const LinearProgressIndicator(color: AppColors.gold),
            error: (e, _) => const SizedBox(),
            data: (s) {
              if (s == null) return const SizedBox();
              final verified = s['verified'] == true;
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: verified
                      ? AppColors.success.withValues(alpha: 0.1)
                      : AppColors.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: verified ? AppColors.success : AppColors.warning),
                ),
                child: Row(children: [
                  Icon(verified ? Icons.verified : Icons.pending_actions,
                    color: verified ? AppColors.success : AppColors.warning, size: 32),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(verified ? 'Compte verifie' : 'Verification en attente',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(verified
                      ? 'Vous beneficiez du badge LuxDar verifie.'
                      : 'Televerez une piece d\'identite pour activer la verification.',
                      style: Theme.of(context).textTheme.bodySmall),
                  ])),
                ]),
              );
            },
          ),
          const SizedBox(height: 24),
          Text('Televerser un document',
            style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          ..._kinds.map((k) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              tileColor: Theme.of(context).colorScheme.surfaceContainerHighest,
              leading: Icon(k.$3, color: AppColors.gold),
              title: Text(k.$2),
              trailing: _uploading
                  ? const SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.gold))
                  : const Icon(Icons.upload_file),
              onTap: _uploading ? null : () => _pickAndUpload(k.$1),
            ),
          )),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.gold),
            onPressed: _uploading ? null : _submitKyc,
            icon: const Icon(Icons.verified_user_outlined),
            label: const Text('Soumettre mon KYC'),
          ),
          const SizedBox(height: 24),
          Text('Mes documents',
            style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          docs.when(
            loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
            error: (e, _) => const Text('Connectez-vous pour voir vos documents.'),
            data: (items) {
              if (items.isEmpty) return const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Aucun document televerse.'),
              );
              return Column(children: items.map((d) {
                final m = d as Map<String, dynamic>;
                final kind = m['kind'] as String;
                return ListTile(
                  leading: Icon(_iconFor(kind), color: AppColors.gold),
                  title: Text(_labelFor(kind)),
                  subtitle: Text('${(m['created_at'] as String).split('T').first} • ${m['status'] ?? 'pending'}'),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(icon: const Icon(Icons.visibility_outlined),
                      onPressed: () => _open(m['url'] as String)),
                    IconButton(icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                      onPressed: () => _delete(m['id'] as String)),
                  ]),
                );
              }).toList());
            },
          ),
          const SizedBox(height: 32),
        ]),
      ),
    );
  }
}
