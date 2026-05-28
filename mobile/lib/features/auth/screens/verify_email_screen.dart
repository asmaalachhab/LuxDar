import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth_controller.dart';

class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final code = _code.text.trim();
    if (code.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Entrez le code OTP.')));
      return;
    }
    final ok = await ref.read(authControllerProvider.notifier).verifyEmail(code);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Email validé avec succès.')));
      context.go('/home');
    } else {
      final err = ref.read(authControllerProvider).error ?? 'Code OTP invalide ou expiré.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    }
  }

  Future<void> _resend() async {
    final ok = await ref.read(authControllerProvider.notifier).sendEmailOtp();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'Nouveau code envoyé.' : (ref.read(authControllerProvider).error ?? 'Erreur envoi OTP.'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Validation email')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Vérifiez votre email', style: Theme.of(context).textTheme.displaySmall),
              const SizedBox(height: 8),
              Text(
                'Entrez le code OTP envoyé à ${auth.user?.email ?? 'votre email'}.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 28),
              TextField(
                controller: _code,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(
                  labelText: 'Code OTP',
                  prefixIcon: Icon(Icons.verified_outlined),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: auth.loading ? null : _verify,
                child: Text(auth.loading ? 'Vérification…' : 'Valider'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: auth.loading ? null : _resend,
                child: const Text('Renvoyer le code'),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => context.go('/home'),
                child: const Text('Continuer sans valider maintenant'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
