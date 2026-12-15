import 'package:flutter/material.dart';

/// Saare colors yahan hain. Brand badalna ho to sirf yahan badlo.
///
/// Light/Dark ke liye: `navy`, `background`, `softBlue`, `softBlue2`,
/// `textGrey`, `surface`, `snack` getters hain. Wo [AppColors.isDark] dekh kar
/// apna rang badalte hain, isliye screens mein kuch change nahi karna.
/// `primary` aur `primaryLight` brand colors hain, dono modes mein same.
class AppColors {
  AppColors._();

  /// ThemeController isko set karta hai. Kabhi khud mat badlo.
  static bool isDark = false;

  // ---- Brand (dono modes mein same) ----
  static const Color primary = Color(0xFF0F5BD8);
  static const Color primaryLight = Color(0xFF2B7BFF);

  // ---- Theme-aware ----
  /// Main text / headings.
  static Color get navy =>
      isDark ? const Color(0xFFF1F5FF) : const Color(0xFF0B1B3F);

  /// Screen background.
  static Color get background =>
      isDark ? const Color(0xFF0B1020) : const Color(0xFFF8FAFF);

  /// Cards, sheets, text fields (pehle Colors.white).
  static Color get surface =>
      isDark ? const Color(0xFF151C30) : const Color(0xFFFFFFFF);

  /// Borders, dividers, progress tracks.
  static Color get softBlue =>
      isDark ? const Color(0xFF26324F) : const Color(0xFFDCE8FF);

  /// Chips, selected tiles, soft fills.
  static Color get softBlue2 =>
      isDark ? const Color(0xFF1B2744) : const Color(0xFFEAF1FF);

  /// Secondary text.
  static Color get textGrey =>
      isDark ? const Color(0xFF9AA6C0) : const Color(0xFF5B6478);

  /// Snackbar background (dono modes mein text white rehta hai).
  static Color get snack =>
      isDark ? const Color(0xFF2A3658) : const Color(0xFF0B1B3F);

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryLight, primary],
  );
}
