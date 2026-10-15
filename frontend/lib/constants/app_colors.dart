import 'package:flutter/material.dart';

class AppColors {
  // Premium LegalConnect navy and gold system
  static const Color primary = Color(0xFF0A1628);
  static const Color secondary = Color(0xFF0F2044);
  static const Color accent = Color(0xFFC9A84C);
  static const Color darkBlue = Color(0xFF0A1628);
  static const Color deepPurple = Color(0xFF0F2044);

  // Background
  static const Color background = Color(0xFF0A1628);
  static const Color cardBackground = Color(0xFF162035);
  static const Color surfaceColor = Color(0xFF1B2A45);

  // Text
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF8B9CBB);
  static const Color textGold = Color(0xFFC9A84C);

  // Status
  static const Color success = Color(0xFF2ECC71);
  static const Color error = Color(0xFFE53935);
  static const Color warning = Color(0xFFFF9800);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF0A1628), Color(0xFF0F2044), Color(0xFF081326)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFB89135), Color(0xFFE1C56A), Color(0xFFC9A84C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0x331B3154), Color(0xEE162035)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
