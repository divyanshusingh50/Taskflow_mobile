import 'package:flutter/material.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';
import 'package:taskflow_mobile/core/utils/date_formatter.dart';
import 'package:taskflow_mobile/core/widgets/status_priority_chips.dart';
import 'package:taskflow_mobile/core/widgets/user_avatar.dart';
import 'package:taskflow_mobile/features/tasks/data/models/task_model.dart';

class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.onTap,
    this.onStatusSelected,
  });

  final TaskModel task;
  final VoidCallback onTap;
  final ValueChanged<TaskStatus>? onStatusSelected;

  Color _priorityBarColor(bool isDark) {
    return switch (task.priority) {
      TaskPriority.high => AppColors.priorityHigh,
      TaskPriority.medium => isDark ? AppColors.muted : AppColors.priorityMedium,
      TaskPriority.low => AppColors.priorityLow,
      TaskPriority.unknown => AppColors.todo,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final barColor = _priorityBarColor(theme.brightness == Brightness.dark);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left priority colour bar (UI Reference Guide)
              Container(width: 4, color: barColor),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  task.title,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    decoration:
                                        task.status == TaskStatus.completed
                                            ? TextDecoration.lineThrough
                                            : null,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  task.project.name,
                                  style: theme.textTheme.bodySmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          if (task.assignedTo != null) ...[
                            const SizedBox(width: 8),
                            UserAvatar(
                              name: task.assignedTo!.name,
                              imageUrl: task.assignedTo!.profileImage,
                              radius: 14,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          PriorityChip(priority: task.priority),
                          const SizedBox(width: 6),
                          if (onStatusSelected != null)
                            PopupMenuButton<TaskStatus>(
                              tooltip: 'Change status',
                              onSelected: onStatusSelected,
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: TaskStatus.todo,
                                  child: Text('To do'),
                                ),
                                PopupMenuItem(
                                  value: TaskStatus.inProgress,
                                  child: Text('In progress'),
                                ),
                                PopupMenuItem(
                                  value: TaskStatus.completed,
                                  child: Text('Completed'),
                                ),
                              ],
                              child: StatusChip(status: task.status),
                            )
                          else
                            StatusChip(status: task.status),
                          const Spacer(),
                          if (task.dueDate != null)
                            Text(
                              task.isOverdue
                                  ? 'Overdue • ${DateFormatter.formatMonthDay(task.dueDate!)}'
                                  : 'Due ${DateFormatter.formatMonthDay(task.dueDate!)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: task.isOverdue
                                    ? AppColors.overdue
                                    : theme.colorScheme.onSurfaceVariant,
                                fontWeight:
                                    task.isOverdue ? FontWeight.w600 : null,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
