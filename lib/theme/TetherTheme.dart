//Adam Montgomery 11/28/2026
//This file was created with the help of Claude code!

import 'package:flutter/material.dart';

/// Tether's color palette, taken from the UI design mockups.
/// Use these instead of hardcoding hex values in views.
class TetherColors {
  TetherColors._();

  static const background = Color(0xFF131317); // screen background
  static const surface = Color(0xFF1E1E24); // cards, mini player
  static const navBar = Color(0xFF18181C); // bottom navigation bar
  static const border = Color(0xFF2A2A31); // dividers, outlines, inactive controls

  static const accent = Color(0xFFFF6B4A); // coral: buttons, likes, selected tab
  static const accentGradientEnd = Color(0xFF8B5CF6); // purple end of artwork gradients

  static const textPrimary = Color(0xFFF5F5F7);
  static const textSecondary = Color(0xFF8E8E96); // timestamps, counts, inactive labels

  static const verified = Color(0xFF4ADE80); // Human-verified badge text
  static const verifiedBackground = Color(0xFF1A3326); // Human-verified badge fill
  static const error = Color(0xFFF87171);
}

/// App-wide theme. Applied once in main.dart so every view inherits it.
class TetherTheme {
  TetherTheme._();

  static ThemeData get dark {
    final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);

    return base.copyWith(
      scaffoldBackgroundColor: TetherColors.background,
      colorScheme: const ColorScheme.dark(
        primary: TetherColors.accent,
        onPrimary: Colors.white,
        secondary: TetherColors.accent,
        surface: TetherColors.surface,
        onSurface: TetherColors.textPrimary,
        error: TetherColors.error,
        outline: TetherColors.border,
      ),
      // Uses the platform's stock font: Roboto on Android/web, San Francisco on iOS.
      textTheme: base.textTheme.apply(
        bodyColor: TetherColors.textPrimary,
        displayColor: TetherColors.textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: TetherColors.background,
        foregroundColor: TetherColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: TetherColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dividerColor: TetherColors.border,
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: TetherColors.navBar,
        surfaceTintColor: Colors.transparent,
        // The mockup marks the selected tab by color only, with no pill.
        indicatorColor: Colors.transparent,
        height: 64,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? TetherColors.accent
                : TetherColors.textSecondary,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? TetherColors.accent
                : TetherColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
