import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Atlassian / Jira-inspired neutral light palette
  static const Color primary = Color(0xFF0052CC);
  static const Color primaryLight = Color(0xFFDEEBFF);
  static const Color secondary = Color(0xFF0065FF);

  static const Color surfaceLight = Color(0xFFF4F5F7);
  static const Color cardLight = Colors.white;
  static const Color borderLight = Color(0xFFDFE1E6);

  static const Color surfaceDark = Color(0xFF1D2125);
  static const Color cardDark = Color(0xFF22272B);
  static const Color borderDark = Color(0xFF38414A);

  static const Color textPrimaryLight = Color(0xFF172B4D);
  static const Color textSecondaryLight = Color(0xFF5E6C84);

  static const Color textPrimaryDark = Color(0xFFF1F2F4);
  static const Color textSecondaryDark = Color(0xFF9FADBC);

  // Status colors (Jira workflow style)
  static const Color todo = Color(0xFF42526E);
  static const Color inProgress = Color(0xFF0052CC);
  static const Color completed = Color(0xFF00875A);
  static const Color overdue = Color(0xFFDE350B);

  // Priority colors
  static const Color priorityLow = Color(0xFF0065FF);
  static const Color priorityMedium = Color(0xFFFF991F);
  static const Color priorityHigh = Color(0xFFDE350B);

  static const Color success = Color(0xFF00875A);
  static const Color warning = Color(0xFFFF991F);
  static const Color error = Color(0xFFDE350B);
}
