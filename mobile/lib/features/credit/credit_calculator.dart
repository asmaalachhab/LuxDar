import 'dart:math' as math;

/// Calculs financiers — toutes valeurs en DH, taux en % annuel.
class CreditCalculator {
  CreditCalculator._();

  /// Mensualite d'un pret amortissable
  static double monthlyPayment({
    required double principal,
    required double annualRatePct,
    required int durationYears,
  }) {
    if (principal <= 0 || durationYears <= 0) return 0;
    final n = durationYears * 12;
    final r = annualRatePct / 100 / 12;
    if (r == 0) return principal / n;
    return principal * r / (1 - math.pow(1 + r, -n));
  }

  /// Cout total du credit (interets uniquement)
  static double totalInterest({
    required double principal,
    required double annualRatePct,
    required int durationYears,
  }) {
    final m = monthlyPayment(
      principal: principal, annualRatePct: annualRatePct, durationYears: durationYears);
    return m * durationYears * 12 - principal;
  }

  /// Frais de notaire au Maroc (approximation : 4–5 % pour acquereur)
  static double notaryFees(double propertyPrice) => propertyPrice * 0.045;

  /// Taxes liees a l'achat (droits d'enregistrement environ 4 %)
  static double registrationTax(double propertyPrice) => propertyPrice * 0.04;

  /// Frais de conservation fonciere (environ 1.5 % + 200 DH timbre)
  static double landRegistryFees(double propertyPrice) => propertyPrice * 0.015 + 200;

  /// Capacite de financement : montant qu'on peut emprunter avec un revenu mensuel donne
  /// (taux d'endettement max 33 %)
  static double maxBorrowable({
    required double monthlyIncome,
    required double annualRatePct,
    required int durationYears,
  }) {
    final maxMonthly = monthlyIncome * 0.33;
    final n = durationYears * 12;
    final r = annualRatePct / 100 / 12;
    if (r == 0) return maxMonthly * n;
    return maxMonthly * (1 - math.pow(1 + r, -n)) / r;
  }
}
