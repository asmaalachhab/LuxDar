import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import 'review_repository.dart';

class WriteReviewSheet extends ConsumerStatefulWidget {
  const WriteReviewSheet({super.key, required this.propertyId});
  final String propertyId;

  static Future<bool?> show(BuildContext context, String propertyId) =>
      showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => WriteReviewSheet(propertyId: propertyId),
      );

  @override
  ConsumerState<WriteReviewSheet> createState() => _WriteReviewSheetState();
}

class _WriteReviewSheetState extends ConsumerState<WriteReviewSheet> {
  double _rating = 5;
  double _cleanliness = 5;
  double _location = 5;
  double _communication = 5;
  double _value = 5;
  final _comment = TextEditingController();
  bool _submitting = false;

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      await ref.read(reviewRepositoryProvider).create(
        propertyId: widget.propertyId,
        rating: _rating,
        cleanliness: _cleanliness,
        location: _location,
        communication: _communication,
        value: _value,
        comment: _comment.text.trim().isEmpty ? null : _comment.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString().contains('401')
              ? 'Connectez-vous pour laisser un avis.'
              : 'Erreur. Reessayez.')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Widget _stars(String label, double value, ValueChanged<double> on) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        SizedBox(width: 140, child: Text(label)),
        Expanded(
          child: Row(mainAxisAlignment: MainAxisAlignment.end, children: List.generate(5, (i) {
            final filled = i < value;
            return IconButton(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              constraints: const BoxConstraints(minWidth: 32),
              onPressed: () => on((i + 1).toDouble()),
              icon: Icon(filled ? Icons.star : Icons.star_border, color: AppColors.gold),
            );
          })),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20,
          MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(
            color: AppColors.gray300, borderRadius: BorderRadius.circular(4)))),
          const SizedBox(height: 16),
          Text('Votre avis', style: theme.textTheme.titleLarge),
          const SizedBox(height: 16),
          _stars('Note globale', _rating, (v) => setState(() => _rating = v)),
          _stars('Proprete', _cleanliness, (v) => setState(() => _cleanliness = v)),
          _stars('Emplacement', _location, (v) => setState(() => _location = v)),
          _stars('Communication', _communication, (v) => setState(() => _communication = v)),
          _stars('Rapport qualite-prix', _value, (v) => setState(() => _value = v)),
          const SizedBox(height: 14),
          TextField(
            controller: _comment, maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Partagez votre experience (optionnel)',
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: _submitting ? null : _submit,
            child: Text(_submitting ? 'Envoi...' : 'Publier mon avis'),
          ),
        ]),
      ),
    );
  }
}
