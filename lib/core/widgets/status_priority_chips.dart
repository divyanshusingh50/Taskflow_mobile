import 'package:flutter/material.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final TaskStatus status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      TaskStatus.todo => AppColors.todo,
      TaskStatus.inProgress => AppColors.inProgress,
      TaskStatus.completed => AppColors.completed,
      TaskStatus.unknown => AppColors.muted,
    };

    return _LabelPill(
      label: status.label,
      color: color,
    );
  }
}

class PriorityChip extends StatelessWidget {
  const PriorityChip({super.key, required this.priority});

  final TaskPriority priority;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = switch (priority) {
      TaskPriority.low => AppColors.priorityLow,
      TaskPriority.medium => isDark ? AppColors.muted : AppColors.priorityMedium,
      TaskPriority.high => AppColors.priorityHigh,
      TaskPriority.unknown => AppColors.muted,
    };

    return _LabelPill(
      label: priority.label,
      color: color,
    );
  }
}

class _LabelPill extends StatelessWidget {
  const _LabelPill({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
