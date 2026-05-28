import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import 'visit_repository.dart';

class VisitRequestScreen extends ConsumerStatefulWidget {
  const VisitRequestScreen({super.key, required this.propertyId});
  final String propertyId;

  @override
  ConsumerState<VisitRequestScreen> createState() => _VisitRequestScreenState();
}

class _VisitRequestScreenState extends ConsumerState<VisitRequestScreen> {
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _time = const TimeOfDay(hour: 10, minute: 0);
  final _msg = TextEditingController();
  bool _submitting = false;

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: _time);
    if (t != null) setState(() => _time = t);
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    final dt = DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);
    try {
      await ref.read(visitRepositoryProvider).create(
        propertyId: widget.propertyId, requestedAt: dt, message: _msg.text.trim());
      if (!mounted) return;
      showDialog(context: context, builder: (_) => AlertDialog(
        icon: const Icon(Icons.event_available, color: AppColors.gold, size: 56),
        title: const Text('Demande envoyée'),
        content: const Text("Votre rendez-vous agent est créé comme demande de visite. L’agent vous contactera pour confirmer le créneau."),
        actions: [
          TextButton(onPressed: () => Navigator.of(context)..pop()..pop(), child: const Text('OK')),
        ],
      ));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString().contains('401')
              ? 'Connectez-vous pour demander une visite.'
              : e.toString().contains('409')
                  ? 'Agent indisponible sur ce créneau.'
                  : 'Erreur. Réessayez.')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Demander une visite')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Quand souhaitez-vous visiter ?',
              style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            Card(
              elevation: 0,
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Column(children: [
                ListTile(
                  leading: const Icon(Icons.calendar_today, color: AppColors.gold),
                  title: const Text('Date'),
                  subtitle: Text(
                    '${_date.day}/${_date.month.toString().padLeft(2, "0")}/${_date.year}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onTap: _pickDate,
                ),
                const Divider(height: 0),
                ListTile(
                  leading: const Icon(Icons.schedule, color: AppColors.gold),
                  title: const Text('Heure'),
                  subtitle: Text(_time.format(context),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                  onTap: _pickTime,
                ),
              ]),
            ),
            const SizedBox(height: 20),
            Text('Message à l\'agent (optionnel)',
              style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _msg,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Bonjour, je souhaiterais visiter ce bien…',
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _submitting ? null : _submit,
              child: Text(_submitting ? 'Envoi…' : 'Envoyer la demande'),
            ),
          ],
        ),
      ),
    );
  }
}
