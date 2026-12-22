import 'package:flutter/material.dart';

class ChessTokens {
  static const bgCanvas = Color(0xFFF8F9FA);
  static const bgSurface = Color(0xFFFFFFFF);
  static const bgSubtle = Color(0xFFF1F5F9);
  static const brandPrimary = Color(0xFF15803D);
  static const brandSoft = Color(0xFFDCFCE7);
  static const textPrimary = Color(0xFF111827);
  static const textSecondary = Color(0xFF6B7280);
  static const borderDefault = Color(0xFFE5E7EB);
  static const statusGain = Color(0xFF15803D);
  static const statusGainSoft = Color(0xFFDCFCE7);
  static const statusLoss = Color(0xFFB91C1C);
  static const statusLossSoft = Color(0xFFFEE2E2);
  static const gold = Color(0xFFD97706);
  static const goldSoft = Color(0xFFFEF3C7);
}

ThemeData buildChessTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: ChessTokens.brandPrimary,
    primary: ChessTokens.brandPrimary,
    surface: ChessTokens.bgSurface,
    error: ChessTokens.statusLoss,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: ChessTokens.bgCanvas,
    appBarTheme: const AppBarTheme(
      backgroundColor: ChessTokens.bgSurface,
      foregroundColor: ChessTokens.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        color: ChessTokens.textPrimary,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
    ),
    cardTheme: CardThemeData(
      color: ChessTokens.bgSurface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: ChessTokens.borderDefault),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: ChessTokens.bgSubtle,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: ChessTokens.borderDefault),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: ChessTokens.borderDefault),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: ChessTokens.brandPrimary, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: ChessTokens.brandPrimary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: ChessTokens.bgSurface,
      indicatorColor: ChessTokens.brandSoft,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final active = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          color: active ? ChessTokens.brandPrimary : ChessTokens.textSecondary,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final active = states.contains(WidgetState.selected);
        return IconThemeData(
          color: active ? ChessTokens.brandPrimary : ChessTokens.textSecondary,
        );
      }),
    ),
  );
}
