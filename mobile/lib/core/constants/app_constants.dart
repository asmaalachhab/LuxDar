class AppConstants {
  AppConstants._();

  // Base URL : changez pour votre IP locale en test physique :
  //  - Émulateur Android : http://10.0.2.2:4000
  //  - iOS simulator     : http://localhost:4000
  //  - Téléphone réel    : http://<IP_DE_VOTRE_PC>:4000
  static const String apiBaseUrl = String.fromEnvironment(
    'LUXDAR_API_URL',
    defaultValue: 'http://10.66.228.76:4000/api/v1',
  );

  static const String appName = 'LuxDar';
  static const String appTagline = 'L\'immobilier de luxe au Maroc';

  // Devise
  static const String currency = 'DH';

  // Stockage sécurisé
  static const String kAccessToken = 'luxdar.access';
  static const String kRefreshToken = 'luxdar.refresh';
  static const String kThemeMode = 'luxdar.theme';
  static const String kLanguage = 'luxdar.lang';
}
