import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// OPTIMAL brand colors.
class OptimalColors {
  // Brand
  static const accent = Color(0xFF6C4EFF);
  static const accent2 = Color(0xFF00C8FF);
  static const lightAccent2 = Color(0xFF007C9E);
  static const pop = Color(0xFFFF5FA2);

  // Light mode
  static const lightBg = Color(0xFFF7F8FC);
  static const lightPanel = Color(0xFFFFFFFF);
  static const lightPanel2 = Color(0xFFF0EDFF);
  static const lightText = Color(0xFF17152F);
  static const lightMuted = Color(0xFF6B6A80);
  static const lightBorder = Color(0xFFE4E2EF);

  // Dark mode
  static const darkBg = Color(0xFF0D0B20);
  static const darkPanel = Color(0xFF171431);
  static const darkPanel2 = Color(0xFF211C4A);
  static const darkText = Color(0xFFF7F5FF);
  static const darkMuted = Color(0xFFB7B2D0);
  static const darkBorder = Color(0xFF38315F);

  static const logoGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accent, accent2, pop],
  );
}

class OptimalTheme {
  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: OptimalColors.accent,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: GoogleFonts.manrope().fontFamily,

      scaffoldBackgroundColor: OptimalColors.lightBg,

      colorScheme: colorScheme.copyWith(
        primary: OptimalColors.accent,
        onPrimary: Colors.white,
        secondary: OptimalColors.lightAccent2,
        surface: OptimalColors.lightPanel,
      ),

      cardTheme: CardThemeData(
        color: OptimalColors.lightPanel,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: OptimalColors.lightBorder),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: OptimalColors.accent,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: OptimalColors.lightPanel2,
        selectedColor: OptimalColors.accent.withValues(alpha: .14),
        side: const BorderSide(color: OptimalColors.lightBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        labelStyle: const TextStyle(
          color: OptimalColors.lightText,
          fontWeight: FontWeight.w600,
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: OptimalColors.lightPanel,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: const TextStyle(
          color: OptimalColors.lightText,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
        contentTextStyle: const TextStyle(
          color: OptimalColors.lightMuted,
          height: 1.45,
        ),
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: OptimalColors.lightPanel,
        showDragHandle: true,
        modalBackgroundColor: OptimalColors.lightPanel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: OptimalColors.lightText,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 68,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: OptimalColors.lightText,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -.35,
        ),
        iconTheme: IconThemeData(color: OptimalColors.lightText),
      ),

      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: OptimalColors.lightPanel,
        indicatorColor: OptimalColors.accent.withValues(alpha: 0.12),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          return TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? OptimalColors.accent
                : OptimalColors.lightMuted,
          );
        }),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: OptimalColors.lightText,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: OptimalColors.lightPanel,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 17,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: OptimalColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: OptimalColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: OptimalColors.accent, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.redAccent, width: 2),
        ),
        labelStyle: const TextStyle(color: OptimalColors.lightMuted),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: OptimalColors.accent,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: OptimalColors.accent,
          minimumSize: const Size(0, 50),
          side: const BorderSide(color: OptimalColors.accent),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: OptimalColors.accent),
      ),

      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ),

      dividerTheme: const DividerThemeData(color: OptimalColors.lightBorder),

      textTheme: const TextTheme(
        displayLarge: TextStyle(
          color: OptimalColors.lightText,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.7,
        ),
        displayMedium: TextStyle(
          color: OptimalColors.lightText,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.45,
        ),
        headlineMedium: TextStyle(
          color: OptimalColors.lightText,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        headlineSmall: TextStyle(
          color: OptimalColors.lightText,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1,
        ),
        titleLarge: TextStyle(
          color: OptimalColors.lightText,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
        titleMedium: TextStyle(
          color: OptimalColors.lightText,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(color: OptimalColors.lightText, height: 1.45),
        bodyMedium: TextStyle(color: OptimalColors.lightText, height: 1.4),
        bodySmall: TextStyle(color: OptimalColors.lightMuted, height: 1.35),
      ),
    );
  }

  static ThemeData dark() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: OptimalColors.accent,
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: GoogleFonts.manrope().fontFamily,

      scaffoldBackgroundColor: OptimalColors.darkBg,

      colorScheme: colorScheme.copyWith(
        primary: OptimalColors.accent,
        onPrimary: Colors.white,
        secondary: OptimalColors.accent2,
        surface: OptimalColors.darkPanel,
      ),

      cardTheme: CardThemeData(
        color: OptimalColors.darkPanel,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: OptimalColors.darkBorder),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: OptimalColors.accent,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: OptimalColors.darkPanel2,
        selectedColor: OptimalColors.accent.withValues(alpha: .24),
        side: const BorderSide(color: OptimalColors.darkBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        labelStyle: const TextStyle(
          color: OptimalColors.darkText,
          fontWeight: FontWeight.w600,
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: OptimalColors.darkPanel,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: const TextStyle(
          color: OptimalColors.darkText,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
        contentTextStyle: const TextStyle(
          color: OptimalColors.darkMuted,
          height: 1.45,
        ),
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: OptimalColors.darkPanel,
        showDragHandle: true,
        modalBackgroundColor: OptimalColors.darkPanel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: OptimalColors.darkText,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 68,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: OptimalColors.darkText,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -.35,
        ),
        iconTheme: IconThemeData(color: OptimalColors.darkText),
      ),

      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: OptimalColors.darkPanel,
        indicatorColor: OptimalColors.accent2.withValues(alpha: 0.16),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          return TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? OptimalColors.accent2
                : OptimalColors.darkMuted,
          );
        }),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: OptimalColors.darkPanel2,
        contentTextStyle: const TextStyle(color: OptimalColors.darkText),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: OptimalColors.darkPanel,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 17,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: OptimalColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: OptimalColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: OptimalColors.accent2, width: 2),
        ),
        labelStyle: const TextStyle(color: OptimalColors.darkMuted),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: OptimalColors.accent,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: OptimalColors.accent2,
          minimumSize: const Size(0, 50),
          side: const BorderSide(color: OptimalColors.accent2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: OptimalColors.accent2),
      ),

      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ),

      dividerTheme: const DividerThemeData(color: OptimalColors.darkBorder),

      textTheme: const TextTheme(
        displayLarge: TextStyle(
          color: OptimalColors.darkText,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.7,
        ),
        displayMedium: TextStyle(
          color: OptimalColors.darkText,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.45,
        ),
        headlineMedium: TextStyle(
          color: OptimalColors.darkText,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        headlineSmall: TextStyle(
          color: OptimalColors.darkText,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1,
        ),
        titleLarge: TextStyle(
          color: OptimalColors.darkText,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
        titleMedium: TextStyle(
          color: OptimalColors.darkText,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(color: OptimalColors.darkText, height: 1.45),
        bodyMedium: TextStyle(color: OptimalColors.darkText, height: 1.4),
        bodySmall: TextStyle(color: OptimalColors.darkMuted, height: 1.35),
      ),
    );
  }
}
