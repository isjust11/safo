import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Backgrounds
  static const background = Color(0xFF0D0D12);
  static const surface = Color(0xFF16161F);
  static const surfaceGlass = Color(0x0FFFFFFF); // rgba(255,255,255,0.06)

  static const lightBackground = Color(0xFFF2F2F7);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceGlass = Color(0x0F000000);

  // Accent
  static const accent = Color(0xFF10B981);
  static const accentGold = Color(0xFFD4AF37);

  // Text
  static const textPrimary = Color(0xFFF5F5F7);
  static const textSecondary = Color(0xFF8E8E93);
  static const lightTextPrimary = Color(0xFF1C1C1E);
  static const lightTextSecondary = Color(0xFF8E8E93);

  // Semantic
  static const danger = Color(0xFFFF453A);

  // Backward-compat aliases
  static const muted = textSecondary;
  static const onBackground = textPrimary;
  static const primary = accent;
  static const error = danger;
}
