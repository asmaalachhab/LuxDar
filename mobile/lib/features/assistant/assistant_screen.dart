import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/widgets/property_card.dart';
import 'assistant_repository.dart';

class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _controller = TextEditingController(text: 'Je cherche une villa Casablanca piscine sous 4M DH');
  AssistantResponse? _response;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await ref.read(assistantRepositoryProvider).chat(text);
      if (!mounted) return;
      setState(() => _response = response);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Assistant indisponible. Vérifiez API/backend.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Assistant IA LuxDar')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Décris ton besoin immobilier', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text('Exemple : villa Casablanca piscine sous 4M DH', style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: 'Je cherche une villa Casablanca piscine sous 4M DH',
              suffixIcon: IconButton(
                icon: const Icon(Icons.send),
                onPressed: _loading ? null : _send,
              ),
            ),
            onSubmitted: (_) => _send(),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _loading ? null : _send,
            icon: _loading
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.auto_awesome),
            label: const Text('Trouver des recommandations'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          if (_response != null) ...[
            const SizedBox(height: 18),
            _AssistantAnswer(response: _response!),
            const SizedBox(height: 18),
            Text('Biens recommandés', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            for (final property in _response!.properties) ...[
              PropertyCard(
                property: property,
                wide: true,
                onTap: () => context.push('/property/${property.id}'),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ],
      ),
    );
  }
}

class _AssistantAnswer extends StatelessWidget {
  const _AssistantAnswer({required this.response});
  final AssistantResponse response;

  @override
  Widget build(BuildContext context) {
    final leadId = response.lead?['id']?.toString();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.gold.withOpacity(.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.gold.withOpacity(.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: const [
            Icon(Icons.auto_awesome, color: AppColors.gold),
            SizedBox(width: 8),
            Text('Réponse Assistant IA', style: TextStyle(fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 10),
          Text(response.answer),
          if (leadId != null) ...[
            const SizedBox(height: 10),
            Text('Lead CRM créé : ${leadId.substring(0, 8)}', style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}
