import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/app_colors.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;

  static const _pages = [
    _OBPage(
      image: 'https://images.unsplash.com/photo-1600585154340-be6161a56a0c?w=1600',
      title: "L'immobilier de luxe, simplifié",
      subtitle: "Trouvez villas, appartements et riads d'exception, partout au Maroc.",
    ),
    _OBPage(
      image: 'https://images.unsplash.com/photo-1613977257363-707ba9348227?w=1600',
      title: 'Vente, location longue ou courte durée',
      subtitle: "Un seul endroit pour acheter, louer ou réserver vos prochaines nuits.",
    ),
    _OBPage(
      image: 'https://images.unsplash.com/photo-1582268611958-ebfd161ef9cf?w=1600',
      title: 'Une expérience LuxDar',
      subtitle: 'Agents vérifiés, prix transparents en DH, expérience premium.',
    ),
  ];

  Future<void> _finish() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('onboarding_seen', true);
    if (mounted) context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final last = _index == _pages.length - 1;
    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: _pages.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) => _pages[i],
          ),
          Positioned(
            top: 50, right: 20,
            child: TextButton(
              onPressed: _finish,
              child: const Text('Passer', style: TextStyle(color: AppColors.cream)),
            ),
          ),
          Positioned(
            left: 0, right: 0, bottom: 40,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_pages.length, (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _index ? 28 : 8, height: 8,
                    decoration: BoxDecoration(
                      color: i == _index ? AppColors.gold : AppColors.cream.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  )),
                ),
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: ElevatedButton(
                    onPressed: () {
                      if (last) {
                        _finish();
                      } else {
                        _controller.nextPage(
                          duration: const Duration(milliseconds: 400),
                          curve: Curves.easeOut,
                        );
                      }
                    },
                    child: Text(last ? 'Commencer' : 'Suivant'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OBPage extends StatelessWidget {
  const _OBPage({required this.image, required this.title, required this.subtitle});
  final String image;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.network(image, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(color: AppColors.gray800)),
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Colors.transparent, Color(0xCC0B0B0D), AppColors.black],
              stops: [0.2, 0.7, 1.0],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 0, 28, 200),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                style: const TextStyle(
                  color: AppColors.cream, fontSize: 32, fontWeight: FontWeight.w700, height: 1.15,
                )),
              const SizedBox(height: 12),
              Text(subtitle,
                style: TextStyle(color: AppColors.cream.withValues(alpha: 0.8), fontSize: 16, height: 1.4)),
            ],
          ),
        ),
      ],
    );
  }
}
