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

    final glassFill = isDark
        ? AppColors.cardDark.withValues(alpha: 0.84)
        : Colors.white.withValues(alpha: 0.84);
    final glassBorder = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : AppColors.peachPopBorder.withValues(alpha: 0.75);
    final activeBg = isDark
        ? AppColors.peachPop.withValues(alpha: 0.20)
        : AppColors.peachPopLight;
    final activeColor =
        isDark ? AppColors.peachPopBright : AppColors.peachPop;
    final inactiveColor =
        isDark ? AppColors.muted : AppColors.peachPopMuted;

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
                      alpha: isDark ? 0.30 : 0.08,
                    ),
                    blurRadius: 18,
                    spreadRadius: 0,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: glassFill,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: glassBorder, width: 1),
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isCompact ? 6 : 10,
                        vertical: 6,
                      ),
                      child: Row(
                        children: List.generate(items.length, (index) {
                          final item = items[index];
                          final selected = index == selectedIndex;
                          final color = selected ? activeColor : inactiveColor;
                          final iconWidget = Badge.count(
                            isLabelVisible: item.badgeCount > 0,
                            count: item.badgeCount,
                            backgroundColor: AppColors.peachPop,
                            textColor: Colors.white,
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
