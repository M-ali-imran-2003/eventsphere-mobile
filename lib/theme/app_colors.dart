import 'package:flutter/material.dart';

/// Brand palette copied from the web panel so web and mobile match.
class AppColors {
  AppColors._();

  // Brand scale (web panel)
  static const Color brand25 = Color(0xFFF4FBF9);
  static const Color brand50 = Color(0xFFE7F6F2);
  static const Color brand100 = Color(0xFFD0EFEA);
  static const Color brand200 = Color(0xFFAEE0D4);
  static const Color brand300 = Color(0xFF6FCF97);
  static const Color brand400 = Color(0xFF4DBA9F);
  static const Color brand500 = Color(0xFF2FA084);
  static const Color brand600 = Color(0xFF24846C);
  static const Color brand700 = Color(0xFF1F6F5F);
  static const Color brand800 = Color(0xFF185549);
  static const Color brand900 = Color(0xFF13443A);
  static const Color brand950 = Color(0xFF0A2721);

  // Semantic colors (names kept from the original skeleton)
  static const Color primary = brand500;
  static const Color secondary = brand300;
  static const Color background = brand25;
  static const Color surface = Colors.white;
  static const Color error = Color(0xFFDC2626);
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFF59E0B);
  static const Color textPrimary = brand950;
  static const Color textSecondary = brand800;

  // Page background gradients (web panel)
  static const List<Color> lightGradient = [
    Color(0xFFA8DCC9),
    Color(0xFF7FC2AA),
    Color(0xFF5FB097),
  ];
  static const List<Color> darkGradient = [
    Color(0xFF0C111D),
    Color(0xFF08201B),
  ];

  // Dark mode card color (derived, not from the web panel)
  static const Color darkSurface = Color(0xFF0F1D1B);
}