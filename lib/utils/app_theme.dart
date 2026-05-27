import 'package:flutter/material.dart';

class AppTheme {
  // ── Health & Clarity Design Tokens ────────────────────────────────────────
  static const Color sagePrimary  = Color(0xFF5E9B71);
  static const Color mintAccent   = Color(0xFF8DC6A5);
  static const Color mintLight    = Color(0xFFD2EDE1);
  static const Color bgPage       = Color(0xFFF5F8F6);
  static const Color cardWhite    = Color(0xFFFFFFFF);
  static const Color borderSubtle = Color(0xFFE3EBE6);
  static const Color textDark     = Color(0xFF1C2B24);
  static const Color textMuted    = Color(0xFF6B7D74);
  static const Color proteinBlue  = Color(0xFF5B91D4);
  static const Color carbsAmber   = Color(0xFFE8A838);
  static const Color fatsPurple   = Color(0xFFAB7FD4);
  static const Color dangerRed    = Color(0xFFE05555);
  static const Color waterBlue    = Color(0xFF4BA3C7);
  static const double cardRadius  = 12.0;

  static List<BoxShadow> get cardShadow => const <BoxShadow>[
        BoxShadow(
          color: Color(0x0D000000),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
        BoxShadow(
          color: Color(0x05000000),
          blurRadius: 4,
          offset: Offset(0, 1),
        ),
      ];

  static ThemeData light() {
    final base = ColorScheme.fromSeed(
      seedColor: sagePrimary,
      brightness: Brightness.light,
    ).copyWith(
      primary: sagePrimary,
      secondary: mintAccent,
      surface: cardWhite,
      onSurface: textDark,
      onSurfaceVariant: textMuted,
      outline: borderSubtle,
    );

    return ThemeData(
      colorScheme: base,
      useMaterial3: true,
      scaffoldBackgroundColor: bgPage,
      appBarTheme: const AppBarTheme(
        backgroundColor: cardWhite,
        foregroundColor: textDark,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shadowColor: Color(0x0A000000),
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: cardWhite,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
        margin: EdgeInsets.zero,
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        side: const BorderSide(color: borderSubtle),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardWhite,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          borderSide: const BorderSide(color: borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          borderSide: const BorderSide(color: borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          borderSide: const BorderSide(color: sagePrimary, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: sagePrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(cardRadius),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: sagePrimary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(cardRadius),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: sagePrimary,
          side: const BorderSide(color: sagePrimary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(cardRadius),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: borderSubtle,
        space: 1,
        thickness: 1,
      ),
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: cardWhite,
        selectedIconTheme: IconThemeData(color: sagePrimary),
        selectedLabelTextStyle: TextStyle(
          color: sagePrimary,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
        unselectedIconTheme: IconThemeData(color: textMuted),
        unselectedLabelTextStyle: TextStyle(color: textMuted, fontSize: 12),
        indicatorColor: mintLight,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardWhite,
        indicatorColor: mintLight,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: sagePrimary);
          }
          return const IconThemeData(color: textMuted);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: sagePrimary,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            );
          }
          return const TextStyle(color: textMuted, fontSize: 12);
        }),
      ),
    );
  }

  static ThemeData dark() {
    const Color darkCard   = Color(0xFF1E2B26);
    const Color darkBg     = Color(0xFF121C18);
    const Color darkBorder = Color(0xFF2A3A32);

    final base = ColorScheme.fromSeed(
      seedColor: sagePrimary,
      brightness: Brightness.dark,
    ).copyWith(
      primary: mintAccent,
      secondary: sagePrimary,
      surface: darkCard,
      onSurface: Colors.white,
      onSurfaceVariant: const Color(0xFF9DB5A8),
      outline: darkBorder,
    );

    return ThemeData(
      colorScheme: base,
      useMaterial3: true,
      scaffoldBackgroundColor: darkBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: darkCard,
        foregroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF233029),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          borderSide: const BorderSide(color: darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          borderSide: const BorderSide(color: darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          borderSide: const BorderSide(color: mintAccent, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: mintAccent,
          foregroundColor: darkBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(cardRadius),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: darkCard,
        selectedIconTheme: IconThemeData(color: mintAccent),
        selectedLabelTextStyle: TextStyle(
          color: mintAccent,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
        unselectedIconTheme: IconThemeData(color: Color(0xFF9DB5A8)),
        unselectedLabelTextStyle: TextStyle(
          color: Color(0xFF9DB5A8),
          fontSize: 12,
        ),
        indicatorColor: Color(0xFF2A4A38),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: darkCard,
        indicatorColor: const Color(0xFF2A4A38),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: mintAccent);
          }
          return const IconThemeData(color: Color(0xFF9DB5A8));
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: mintAccent,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            );
          }
          return const TextStyle(color: Color(0xFF9DB5A8), fontSize: 12);
        }),
      ),
    );
  }
}
