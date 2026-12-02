import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';

class GlassNavItem {
  const GlassNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.badgeCount = 0,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final int badgeCount;
}

class GlassBottomNavBar extends StatelessWidget {
  const GlassBottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.items,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<GlassNavItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final glassGradientColors = isDark
        ? [
            AppColors.cardDark.withValues(alpha: 0.74),
            AppColors.surfaceDark.withValues(alpha: 0.62),
          ]
        : [
            Colors.white.withValues(alpha: 0.78),
            AppColors.bg.withValues(alpha: 0.64),
          ];
    final glassBorder = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : AppColors.border.withValues(alpha: 0.90);
    const activeBg = AppColors.primary;
    final activeBorder = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : AppColors.dark.withValues(alpha: 0.08);
    const activeColor = AppColors.bg;
    final inactiveColor = isDark ? AppColors.muted : AppColors.secondary;

    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 360;
          final horizontalOuter = isCompact ? 12.0 : 16.0;

          return Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalOuter,
              4,
              horizontalOuter,
              10,
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.dark.withValues(
                      alpha: isDark ? 0.34 : 0.10,
                    ),
                    blurRadius: 22,
                    spreadRadius: 0,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: glassGradientColors,
                      ),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: glassBorder, width: 1.1),
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isCompact ? 6 : 8,
                        vertical: 6,
                      ),
                      child: Row(
                        children: List.generate(items.length, (index) {
                          final item = items[index];
                          final selected = index == selectedIndex;
                          final color = selected ? activeColor : inactiveColor;
                          final badgeBg = selected
                              ? AppColors.bg
                              : (isDark ? AppColors.bg : AppColors.dark);
                          final badgeFg = selected
                              ? AppColors.dark
                              : (isDark ? AppColors.dark : AppColors.bg);
                          final iconWidget = Badge.count(
                            isLabelVisible: item.badgeCount > 0,
                            count: item.badgeCount,
                            backgroundColor: badgeBg,
                            textColor: badgeFg,
                            child: Icon(
                              selected ? item.selectedIcon : item.icon,
                              color: color,
                              size: isCompact ? 20 : 22,
                            ),
                          );

                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: isCompact ? 2 : 4,
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () => onDestinationSelected(index),
                                  child: AnimatedContainer(
                                    duration:
                                        const Duration(milliseconds: 220),
                                    curve: Curves.easeOutCubic,
                                    padding: EdgeInsets.symmetric(
                                      horizontal: isCompact ? 4 : 8,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? activeBg
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(999),
                                      border: selected
                                          ? Border.all(
                                              color: activeBorder,
                                              width: 0.8,
                                            )
                                          : null,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        iconWidget,
                                        const SizedBox(height: 3),
                                        Text(
                                          item.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: isCompact ? 10.5 : 11.5,
                                            fontWeight: selected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: color,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
