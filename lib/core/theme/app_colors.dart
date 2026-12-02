import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Base Slate palette tokens
  static const Color bg = Color(0xFFF8FAFC);
  static const Color border = Color(0xFFE2E8F0);
  static const Color muted = Color(0xFF94A3B8);
  static const Color primary = Color(0xFF334155);
  static const Color dark = Color(0xFF0F172A);

  static const Color primaryLight = Color(0xFFF1F5F9);
  static const Color secondary = Color(0xFF475569);

  static const Color surfaceLight = Colors.white;
  static const Color cardLight = bg;
  static const Color borderLight = border;

  static const Color surfaceDark = dark;
  static const Color cardDark = Color(0xFF1E293B);
  static const Color borderDark = primary;

  static const Color textPrimaryLight = dark;
  static const Color textSecondaryLight = muted;

  static const Color textPrimaryDark = bg;
  static const Color textSecondaryDark = muted;

  // Status colors: To Do / In Progress / Done
  static const Color todo = muted;
  static const Color inProgress = Color(0xFF3B82F6);
  static const Color completed = Color(0xFF10B981);
  static const Color overdue = Color(0xFFEF4444);

  // Priority colors: High / Med / Low
  static const Color priorityLow = Color(0xFF10B981);
  static const Color priorityMedium = dark;
  static const Color priorityHigh = Color(0xFFEF4444);

  static const Color success = Color(0xFF10B981);
  static const Color successLight = Color(0xFFD1FAE5);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFFEE2E2);

  // Peach Pop accents (Glassmorphic bottom bar & warm member avatars)
  static const Color peachPop = Color(0xFFFF7A59);
  static const Color peachPopBright = Color(0xFFFF9B82);
  static const Color peachPopLight = Color(0xFFFFEDE8);
  static const Color peachPopMuted = Color(0xFF6B5E58);
  static const Color peachPopBorder = Color(0xFFFFD6C9);
}
