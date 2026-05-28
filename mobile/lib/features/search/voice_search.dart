import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../core/theme/app_colors.dart';

class VoiceSearchSheet {
  static Future<String?> show(BuildContext context, {String localeId = 'fr_FR'}) async {
    final stt = SpeechToText();
    final available = await stt.initialize();
    if (!available) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Reconnaissance vocale indisponible sur cet appareil.")),
        );
      }
      return null;
    }
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _Body(stt: stt, localeId: localeId),
    );
  }
}

class _Body extends StatefulWidget {
  const _Body({required this.stt, required this.localeId});
  final SpeechToText stt;
  final String localeId;
  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  String _text = '';
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() => _listening = true);
    await widget.stt.listen(
      localeId: widget.localeId,
      onResult: (r) => setState(() => _text = r.recognizedWords),
    );
  }

  Future<void> _stop() async {
    await widget.stt.stop();
    if (mounted) setState(() => _listening = false);
  }

  @override
  void dispose() {
    widget.stt.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 40, height: 4, decoration: BoxDecoration(
          color: AppColors.gray300, borderRadius: BorderRadius.circular(4))),
        const SizedBox(height: 28),
        AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          width: _listening ? 120 : 90,
          height: _listening ? 120 : 90,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.gold.withValues(alpha: _listening ? 0.25 : 0.1),
          ),
          child: const Icon(Icons.mic, size: 56, color: AppColors.gold),
        ),
        const SizedBox(height: 24),
        Text(_listening ? 'Parlez maintenant…' : 'Appuyez pour continuer',
          style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 18),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Text(_text.isEmpty ? 'Ex : "Villa à Casablanca avec piscine"' : _text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: _text.isEmpty ? AppColors.gray500 : AppColors.gold,
              fontStyle: _text.isEmpty ? FontStyle.italic : FontStyle.normal,
            )),
        ),
        const SizedBox(height: 30),
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(null),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              await _stop();
              if (mounted) Navigator.of(context).pop(_text.isEmpty ? null : _text);
            },
            child: const Text('Utiliser'),
          ),
        ]),
      ]),
    );
  }
}
