import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static TextTheme _buildTextTheme(Color onSurface, Color subdued) {
    final headline = GoogleFonts.playfairDisplayTextTheme();
    final body = GoogleFonts.interTextTheme();
    return TextTheme(
      displayLarge:  headline.displayLarge?.copyWith(color: onSurface, fontWeight: FontWeight.w700, height: 1.05),
      displayMedium: headline.displayMedium?.copyWith(color: onSurface, fontWeight: FontWeight.w700),
      displaySmall:  headline.displaySmall?.copyWith(color: onSurface, fontWeight: FontWeight.w600),
      headlineLarge: headline.headlineLarge?.copyWith(color: onSurface, fontWeight: FontWeight.w700),
      headlineMedium: headline.headlineMedium?.copyWith(color: onSurface, fontWeight: FontWeight.w600),
      headlineSmall: headline.headlineSmall?.copyWith(color: onSurface, fontWeight: FontWeight.w600),
      titleLarge:    headline.titleLarge?.copyWith(color: onSurface, fontWeight: FontWeight.w600),
      titleMedium:   body.titleMedium?.copyWith(color: onSurface, fontWeight: FontWeight.w600),
      titleSmall:    body.titleSmall?.copyWith(color: onSurface, fontWeight: FontWeight.w500),
      bodyLarge:     body.bodyLarge?.copyWith(color: onSurface),
      bodyMedium:    body.bodyMedium?.copyWith(color: onSurface),
      bodySmall:     body.bodySmall?.copyWith(color: subdued),
      labelLarge:    body.labelLarge?.copyWith(color: onSurface, fontWeight: FontWeight.w600, letterSpacing: 0.4),
      labelMedium:   body.labelMedium?.copyWith(color: subdued),
      labelSmall:    body.labelSmall?.copyWith(color: subdued, letterSpacing: 0.6),
    );
  }

  static ThemeData light() {
    const onSurface = AppColors.black;
    const subdued = AppColors.gray600;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.gold,
      primary: AppColors.gold,
      onPrimary: AppColors.black,
      secondary: AppColors.black,
      onSecondary: AppColors.cream,
      surface: AppColors.white,
      onSurface: onSurface,
      surfaceContainerHighest: AppColors.gray100,
      brightness: Brightness.light,
    );
    return _buildBase(scheme, onSurface, subdued, AppColors.cream);
  }

  static ThemeData dark() {
    const onSurface = AppColors.cream;
    const subdued = AppColors.gray300;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.gold,
      primary: AppColors.gold,
      onPrimary: AppColors.black,
      secondary: AppColors.cream,
      onSecondary: AppColors.black,
      surface: AppColors.gray900,
      onSurface: onSurface,
      surfaceContainerHighest: AppColors.gray800,
      brightness: Brightness.dark,
    );
    return _buildBase(scheme, onSurface, subdued, AppColors.black);
  }

  static ThemeData _buildBase(ColorScheme scheme, Color onSurface, Color subdued, Color scaffold) {
    final textTheme = _buildTextTheme(onSurface, subdued);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffold,
        foregroundColor: onSurface,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.gold,
          foregroundColor: AppColors.black,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 16, letterSpacing: 0.4),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: onSurface,
          minimumSize: const Size.fromHeight(54),
          side: BorderSide(color: onSurface.withValues(alpha: 0.3)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 16),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.gold),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        hintStyle: textTheme.bodyMedium?.copyWith(color: subdued),
        labelStyle: textTheme.bodyMedium?.copyWith(color: subdued),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.gold, width: 1.5),
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerHighest,
        side: BorderSide.none,
        labelStyle: textTheme.bodySmall?.copyWith(color: onSurface, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: scaffold,
        selectedItemColor: AppColors.gold,
        unselectedItemColor: subdued,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        showUnselectedLabels: true,
      ),
      dividerTheme: DividerThemeData(color: subdued.withValues(alpha: 0.15), thickness: 1),
    );
  }
}
