import 'package:intl/intl.dart';

/// Formatage des prix en Dirham marocain (DH).
class PriceFormatter {
  PriceFormatter._();

  static final NumberFormat _fmt = NumberFormat.decimalPattern('fr_FR');

  /// 12000 -> "12 000 DH"
  static String dh(num value) => '${_fmt.format(value)} DH';

  /// Selon le type de transaction :
  ///   short_rental : "850 DH / nuit"
  ///   long_rental  : "12 000 DH / mois"
  ///   sale         : "3 500 000 DH"
  static String forTransaction(num value, String transactionType) {
    switch (transactionType) {
      case 'short_rental':
        return '${dh(value)} / nuit';
      case 'long_rental':
        return '${dh(value)} / mois';
      case 'sale':
      default:
        return dh(value);
    }
  }
}
