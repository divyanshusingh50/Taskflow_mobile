import 'package:flutter/material.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';

class ColorUtils {
  ColorUtils._();

  static Color fromHex(String? hex, {Color fallback = AppColors.primary}) {
    if (hex == null || hex.trim().isEmpty) return fallback;
    final clean = hex.trim().replaceFirst('#', '');
    if (clean.length == 6) {
      final parsed = int.tryParse('FF$clean', radix: 16);
      if (parsed != null) return Color(parsed);
    } else if (clean.length == 8) {
      final parsed = int.tryParse(clean, radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return fallback;
  }
}
