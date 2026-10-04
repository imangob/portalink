import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData claro() {
    final esquema = ColorScheme.fromSeed(
      seedColor: AppColors.azul,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.azulMarino,
      onPrimary: Colors.white,
      secondary: AppColors.naranja,
      onSecondary: Colors.white,
      tertiary: AppColors.azulUpjr,
      surface: Colors.white,
      onSurface: AppColors.tinta,
      error: AppColors.error,
    );

    final bordeRedondo = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: esquema,
      scaffoldBackgroundColor: AppColors.azulHielo,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.azulMarino,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.naranja,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: bordeRedondo,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.azulMarino,
          side: const BorderSide(color: AppColors.azulMarino),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: bordeRedondo,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.azulMarino),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.lineaRejilla),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.naranja, width: 2),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: AppColors.naranjaSuave,
      ),
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: Colors.white,
        indicatorColor: AppColors.naranjaSuave,
        selectedIconTheme: IconThemeData(color: AppColors.naranja),
        selectedLabelTextStyle: TextStyle(
          color: AppColors.azulMarino,
          fontWeight: FontWeight.w700,
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.azulMarino,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.naranja,
        linearTrackColor: AppColors.azulHielo,
      ),
    );
  }
}
