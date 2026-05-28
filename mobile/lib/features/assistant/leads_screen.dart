import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'assistant_repository.dart';

final leadsFutureProvider = FutureProvider.autoDispose<List<CrmLead>>(
  (ref) => ref.watch(assistantRepositoryProvider).leads(),
);

class LeadsScreen extends ConsumerWidget {
  const LeadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leads = ref.watch(leadsFutureProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('CRM Leads')),
      body: leads.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('Impossible de charger les leads')),
        data: (items) => items.isEmpty
            ? const Center(child: Text('Aucun lead pour le moment'))
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemBuilder: (_, i) {
                  final lead = items[i];
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.person_search_outlined),
                      title: Text(lead.queryText ?? 'Lead immobilier'),
                      subtitle: Text([
                        if (lead.city != null) lead.city!,
                        if (lead.budgetMax != null) '${lead.budgetMax} DH',
                        'statut: ${lead.status}',
                      ].join(' • ')),
                    ),
                  );
                },
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemCount: items.length,
              ),
      ),
    );
  }
}
