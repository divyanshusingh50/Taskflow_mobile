import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // TaskFlow UI Reference Guide colour palette
  static const Color primary = Color(0xFF4F46E5);
  static const Color primaryLight = Color(0xFFEEF2FF);
  static const Color secondary = Color(0xFF3B82F6);

  static const Color surfaceLight = Color(0xFFF5F6FA);
  static const Color cardLight = Colors.white;
  static const Color borderLight = Color(0xFFE5E7EB);

  static const Color surfaceDark = Color(0xFF111827);
  static const Color cardDark = Color(0xFF1F2937);
  static const Color borderDark = Color(0xFF374151);

  static const Color textPrimaryLight = Color(0xFF111827);
  static const Color textSecondaryLight = Color(0xFF6B7280);

  static const Color textPrimaryDark = Color(0xFFF9FAFB);
  static const Color textSecondaryDark = Color(0xFF9CA3AF);

  // Status colors: To Do / In Progress / Done
  static const Color todo = Color(0xFF6B7280);
  static const Color inProgress = Color(0xFF3B82F6);
  static const Color completed = Color(0xFF10B981);
  static const Color overdue = Color(0xFFEF4444);

  // Priority colors: High / Med / Low
  static const Color priorityLow = Color(0xFF10B981);
  static const Color priorityMedium = Color(0xFFF59E0B);
  static const Color priorityHigh = Color(0xFFEF4444);

  static const Color success = Color(0xFF10B981);
  static const Color successLight = Color(0xFFD1FAE5);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFFEE2E2);
}
