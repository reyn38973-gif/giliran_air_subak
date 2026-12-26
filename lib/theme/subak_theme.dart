import 'package:flutter/material.dart';

/// Palet warna tema "Modern Organic Subak".
class SubakColors {
  static const Color canvas = Color(0xFFF5F4F0);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color softSage = Color(0xFFEFF3E4);
  static const Color softSageStrong = Color(0xFFE3EAD2);

  static const Color forest = Color(0xFF24371B);
  static const Color forestLight = Color(0xFF334B27);
  static const Color olive = Color(0xFF8AA64D);

  static const Color textPrimary = Color(0xFF1E261A);
  static const Color textSecondary = Color(0xFF6B7268);
  static const Color border = Color(0xFFE4E6DD);

  // Warna semantik kalem
  static const Color successText = Color(0xFF2F6429);
  static const Color successBg = Color(0xFFE4F0E0);

  static const Color warningText = Color(0xFF9F5324);
  static const Color warningBg = Color(0xFFF7E9DF);

  static const Color dangerText = Color(0xFFA03B30);
  static const Color dangerBg = Color(0xFFF8E5E3);
}

class SubakTheme {
  static ThemeData light() {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: SubakColors.forest,
      brightness: Brightness.light,
      primary: SubakColors.forest,
      onPrimary: Colors.white,
      primaryContainer: SubakColors.softSage,
      onPrimaryContainer: SubakColors.forest,
      secondary: SubakColors.olive,
      onSecondary: Colors.white,
      secondaryContainer: SubakColors.softSage,
      onSecondaryContainer: SubakColors.textPrimary,
      surface: SubakColors.surface,
      onSurface: SubakColors.textPrimary,
      onSurfaceVariant: SubakColors.textSecondary,
      error: SubakColors.dangerText,
      onError: Colors.white,
      errorContainer: SubakColors.dangerBg,
      onErrorContainer: SubakColors.dangerText,
      outline: SubakColors.textSecondary,
      outlineVariant: SubakColors.border,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: SubakColors.canvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: SubakColors.canvas,
        foregroundColor: SubakColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: SubakColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: SubakColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: SubakColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        hintStyle: const TextStyle(color: SubakColors.textSecondary),
        labelStyle: const TextStyle(
          color: SubakColors.textSecondary,
          fontWeight: FontWeight.w500,
        ),
        floatingLabelStyle: const TextStyle(
          color: SubakColors.forest,
          fontWeight: FontWeight.w600,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: SubakColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: SubakColors.forest, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: SubakColors.dangerText),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: SubakColors.dangerText,
            width: 1.5,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: SubakColors.forest,
          foregroundColor: Colors.white,
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: SubakColors.forest,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: SubakColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: SubakColors.softSage,
        height: 70,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final bool selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? SubakColors.forest : SubakColors.textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final bool selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? SubakColors.forest : SubakColors.textSecondary,
            size: 24,
          );
        }),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: SubakColors.forest,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: StadiumBorder(),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: SubakColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: SubakColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: SubakColors.forest,
        contentTextStyle: const TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dividerTheme: const DividerThemeData(
        color: SubakColors.border,
        thickness: 1,
      ),
    );
  }
}
