import 'package:flutter/material.dart';

class AppTheme {
  static const Color navyPrimary = Color(0xFF071733);
  static const Color navySecondary = Color(0xFF0F274D);
  static const Color greenPrimary = Color(0xFF009B55);
  static const Color greenDark = Color(0xFF007A43);
  static const Color greenSoft = Color(0xFFE8F7EF);
  static const Color surfaceBg = Color(0xFFF4F7FA);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color borderLight = Color(0xFFE2E8F0);

  static ThemeData lightTheme() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: greenPrimary,
        primary: greenPrimary,
        secondary: navyPrimary,
        surface: cardBg,
        brightness: Brightness.light,
      ),
    );
    return base.copyWith(
      scaffoldBackgroundColor: surfaceBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: navyPrimary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: borderLight, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: greenPrimary, width: 1.6),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: greenPrimary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  static ThemeData darkTheme() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: greenPrimary,
        primary: greenPrimary,
        secondary: const Color(0xFF38BDF8),
        surface: const Color(0xFF111C33),
        brightness: Brightness.dark,
      ),
    );
    return base.copyWith(
      scaffoldBackgroundColor: const Color(0xFF091122),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0D182F),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF111C33),
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.08), width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF16233E),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: greenPrimary, width: 1.6),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: greenPrimary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  static Color statusColor(String status) {
    switch (status.toLowerCase().trim()) {
      case 'delivered':
      case 'paid':
      case 'active':
      case 'online':
        return const Color(0xFF15803D);
      case 'pending':
        return const Color(0xFFB45309);
      case 'confirmed':
      case 'packed':
        return const Color(0xFF0369A1);
      case 'processing':
      case 'preparing':
      case 'shipped':
      case 'on_the_way':
        return const Color(0xFF4338CA);
      case 'out_for_delivery':
        return const Color(0xFF0F766E);
      case 'cancelled':
      case 'failed':
      case 'returned':
        return const Color(0xFFB91C1C);
      case 'refunded':
        return const Color(0xFF6D28D9);
      default:
        return const Color(0xFF475569);
    }
  }

  static Color statusBgColor(String status) {
    switch (status.toLowerCase().trim()) {
      case 'delivered':
      case 'paid':
      case 'active':
      case 'online':
        return const Color(0xFFDCFCE7);
      case 'pending':
        return const Color(0xFFFEF3C7);
      case 'confirmed':
      case 'packed':
        return const Color(0xFFE0F2FE);
      case 'processing':
      case 'preparing':
      case 'shipped':
      case 'on_the_way':
        return const Color(0xFFE0E7FF);
      case 'out_for_delivery':
        return const Color(0xFFCCFBF1);
      case 'cancelled':
      case 'failed':
      case 'returned':
        return const Color(0xFFFEE2E2);
      case 'refunded':
        return const Color(0xFFEDE9FE);
      default:
        return const Color(0xFFF1F5F9);
    }
  }

  static String formatLabel(String raw) {
    if (raw.trim().isEmpty) return 'N/A';
    return raw
        .replaceAll('_', ' ')
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
        .join(' ');
  }
}
