import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import 'credit_calculator.dart';

class CreditSimulatorScreen extends StatefulWidget {
  const CreditSimulatorScreen({super.key, this.initialPropertyPrice});
  final double? initialPropertyPrice;

  @override
  State<CreditSimulatorScreen> createState() => _CreditSimulatorScreenState();
}

class _CreditSimulatorScreenState extends State<CreditSimulatorScreen> {
  late double _propertyPrice;
  double _downPayment = 0;
  double _rate = 5.5;
  int _years = 20;
  double _monthlyIncome = 15000;

  @override
  void initState() {
    super.initState();
    _propertyPrice = widget.initialPropertyPrice ?? 1500000;
    _downPayment = _propertyPrice * 0.20;
  }

  double get _principal => math_max(_propertyPrice - _downPayment, 0);
  double math_max(double a, double b) => a > b ? a : b;

  @override
  Widget build(BuildContext context) {
    final monthly = CreditCalculator.monthlyPayment(
      principal: _principal, annualRatePct: _rate, durationYears: _years);
    final interest = CreditCalculator.totalInterest(
      principal: _principal, annualRatePct: _rate, durationYears: _years);
    final notary = CreditCalculator.notaryFees(_propertyPrice);
    final tax = CreditCalculator.registrationTax(_propertyPrice);
    final registry = CreditCalculator.landRegistryFees(_propertyPrice);
    final totalAcquisition = _propertyPrice + notary + tax + registry;
    final maxBorrowable = CreditCalculator.maxBorrowable(
      monthlyIncome: _monthlyIncome, annualRatePct: _rate, durationYears: _years);
    final debtRatio = monthly / _monthlyIncome * 100;
    final preApproved = debtRatio <= 33 && _monthlyIncome > 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Simulateur de credit')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        // Carte mensualite
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.black, AppColors.gray800],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.gold),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Mensualite estimee',
              style: TextStyle(color: AppColors.cream, fontSize: 13)),
            const SizedBox(height: 6),
            Text(PriceFormatter.dh(monthly),
              style: const TextStyle(color: AppColors.gold,
                fontSize: 36, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('Sur $_years ans a ${_rate.toStringAsFixed(2)} %',
              style: const TextStyle(color: AppColors.cream, fontSize: 12)),
          ]),
        ),
        const SizedBox(height: 20),

        _slider('Prix du bien', _propertyPrice, 100000, 20000000, 50000,
          (v) => setState(() {
            _propertyPrice = v;
            if (_downPayment > _propertyPrice) _downPayment = _propertyPrice * 0.20;
          }), PriceFormatter.dh(_propertyPrice)),
        _slider('Apport personnel', _downPayment, 0, _propertyPrice, 10000,
          (v) => setState(() => _downPayment = v),
          '${PriceFormatter.dh(_downPayment)}  (${(_downPayment / _propertyPrice * 100).toStringAsFixed(1)} %)'),
        _slider('Taux d\'interet (% annuel)', _rate, 1, 10, 0.1,
          (v) => setState(() => _rate = v), '${_rate.toStringAsFixed(2)} %'),
        _slider('Duree (annees)', _years.toDouble(), 5, 30, 1,
          (v) => setState(() => _years = v.round()), '$_years ans'),
        _slider('Revenu mensuel net', _monthlyIncome, 3000, 200000, 500,
          (v) => setState(() => _monthlyIncome = v), PriceFormatter.dh(_monthlyIncome)),

        const SizedBox(height: 16),

        Text('Resume', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        _kpiCard([
          ('Montant emprunte', PriceFormatter.dh(_principal)),
          ('Cout total des interets', PriceFormatter.dh(interest)),
          ('Total rembourse', PriceFormatter.dh(monthly * _years * 12)),
          ('Taux d\'endettement', '${debtRatio.toStringAsFixed(1)} %'),
        ]),

        const SizedBox(height: 16),
        Text('Frais d\'acquisition', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        _kpiCard([
          ('Frais de notaire (≈4,5 %)', PriceFormatter.dh(notary)),
          ('Droits d\'enregistrement (4 %)', PriceFormatter.dh(tax)),
          ('Conservation fonciere (1,5 %)', PriceFormatter.dh(registry)),
          ('Cout total acquisition', PriceFormatter.dh(totalAcquisition)),
        ]),

        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: preApproved
              ? AppColors.success.withValues(alpha: 0.1)
              : AppColors.danger.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: preApproved ? AppColors.success : AppColors.danger),
          ),
          child: Row(children: [
            Icon(preApproved ? Icons.check_circle : Icons.warning,
              color: preApproved ? AppColors.success : AppColors.danger, size: 32),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(preApproved ? 'Pre-approuve' : 'Endettement trop eleve',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 4),
              Text(preApproved
                ? 'Capacite max d\'emprunt : ${PriceFormatter.dh(maxBorrowable)}'
                : 'Augmentez l\'apport ou allongez la duree pour rester sous 33 %.',
                style: Theme.of(context).textTheme.bodySmall),
            ])),
          ]),
        ),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          icon: const Icon(Icons.support_agent),
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Demande de financement envoyee. Un conseiller LuxDar vous contactera.'))),
          label: const Text('Demander un financement'),
        ),
        const SizedBox(height: 24),
        Text('Simulation indicative — non contractuelle.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall),
      ]),
    );
  }

  Widget _slider(String label, double value, double min, double max, double step,
      ValueChanged<double> on, String display) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
          Text(display, style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700)),
        ]),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: AppColors.gold,
            thumbColor: AppColors.gold,
            inactiveTrackColor: AppColors.gold.withValues(alpha: 0.2),
          ),
          child: Slider(
            value: value.clamp(min, max),
            min: min, max: max,
            divisions: ((max - min) / step).round(),
            onChanged: on,
          ),
        ),
      ]),
    );
  }

  Widget _kpiCard(List<(String, String)> items) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.2)),
      ),
      child: Column(children: items.map((p) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Expanded(child: Text(p.$1)),
          Text(p.$2, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.gold)),
        ]),
      )).toList()),
    );
  }
}
