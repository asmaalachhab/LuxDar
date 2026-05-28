import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import 'payment_repository.dart';

class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({super.key, required this.bookingId, required this.amount});
  final String bookingId;
  final double amount;

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  final _card = TextEditingController(text: '4242 4242 4242 4242');
  final _name = TextEditingController(text: 'YOUSSEF DEMO');
  final _exp = TextEditingController(text: '12/28');
  final _cvv = TextEditingController(text: '123');
  String _provider = 'stripe';
  Map<String, dynamic>? _lastIntent;
  bool _processing = false;

  Future<void> _pay() async {
    setState(() => _processing = true);
    try {
      final intent = await ref.read(paymentRepositoryProvider)
          .createIntent(bookingId: widget.bookingId, provider: _provider);
      _lastIntent = intent;
      final result = await ref.read(paymentRepositoryProvider)
          .confirm(paymentId: intent['id'] as String, cardNumber: _card.text);
      final payment = Map<String, dynamic>.from(result['payment']);
      if (!mounted) return;
      if (payment['status'] == 'succeeded') {
        showDialog(context: context, builder: (_) => AlertDialog(
          icon: const Icon(Icons.check_circle, color: AppColors.success, size: 56),
          title: const Text('Paiement reussi'),
          content: Text('Votre réservation est confirmée. Reçu PDF généré : ${result['invoice']?['number'] ?? '—'}.'),
          actions: [
            TextButton(
              onPressed: () { Navigator.pop(context); context.go('/dashboard'); },
              child: const Text('Voir mes reservations'),
            ),
          ],
        ));
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Paiement refuse. Verifiez les informations de carte.')));
        }
      }
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erreur de paiement. Reessayez.')));
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Paiement securise')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.black, AppColors.gray800],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.gold),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Montant a payer',
                  style: TextStyle(color: AppColors.cream, fontSize: 13)),
                const SizedBox(height: 6),
                Text(PriceFormatter.dh(widget.amount),
                  style: const TextStyle(color: AppColors.gold,
                    fontSize: 32, fontWeight: FontWeight.w700)),
              ]),
            ),
            const SizedBox(height: 24),
            Text('Mode de paiement', style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: [
              for (final p in const [('stripe', 'Stripe'), ('apple_pay', 'Apple Pay'), ('google_pay', 'Google Pay')])
                ChoiceChip(
                  label: Text(p.$2),
                  selected: _provider == p.$1,
                  onSelected: (_) => setState(() => _provider = p.$1),
                ),
            ]),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _lastIntent == null
                    ? 'LuxDar crée un PaymentIntent Stripe sécurisé avant confirmation.'
                    : ((_lastIntent?['stripeConfigured'] == true)
                        ? 'Stripe configuré : confirmation liée au PaymentIntent.'
                        : 'Mode démo : ajoute STRIPE_SECRET_KEY pour activer Stripe réel.'),
                style: theme.textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: 18),
            if (_provider == 'stripe') ...[
              TextField(
                controller: _card,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(19),
                ],
                decoration: const InputDecoration(
                  labelText: 'Carte test Stripe',
                  prefixIcon: Icon(Icons.credit_card),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Nom sur la carte'),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: TextField(
                  controller: _exp,
                  decoration: const InputDecoration(labelText: 'MM/AA'),
                )),
                const SizedBox(width: 12),
                Expanded(child: TextField(
                  controller: _cvv, obscureText: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [LengthLimitingTextInputFormatter(4)],
                  decoration: const InputDecoration(labelText: 'CVV'),
                )),
              ]),
            ] else
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(children: [
                  Icon(_provider == 'apple_pay' ? Icons.apple : Icons.android, size: 32),
                  const SizedBox(width: 12),
                  Expanded(child: Text(
                    'Suivez les instructions de ${_provider == "apple_pay" ? "Apple Pay" : "Google Pay"} pour autoriser le paiement.')),
                ]),
              ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _processing ? null : _pay,
              icon: const Icon(Icons.lock_outline),
              label: Text(_processing
                ? 'Traitement...'
                : 'Payer ${PriceFormatter.dh(widget.amount)}'),
            ),
            const SizedBox(height: 12),
            Center(child: Text(
              'Stripe test/demo · carte finissant en 0000 = refus en mode demo',
              style: theme.textTheme.bodySmall)),
          ]),
        ),
      ),
    );
  }
}
