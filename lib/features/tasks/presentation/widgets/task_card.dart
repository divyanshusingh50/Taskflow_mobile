import 'package:flutter/material.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';
import 'package:taskflow_mobile/core/utils/color_utils.dart';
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final projectColor = ColorUtils.fromHex(task.project.color);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: projectColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      task.project.name,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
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
                ],
              ),
              const SizedBox(height: 8),
              Text(
                task.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  decoration: task.status == TaskStatus.completed
                      ? TextDecoration.lineThrough
                      : null,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  PriorityChip(priority: task.priority),
                  if (task.dueDate != null)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.calendar_today_outlined,
                          size: 13,
                          color: task.isOverdue
                              ? AppColors.overdue
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          task.isOverdue
                              ? 'Overdue • ${DateFormatter.formatDate(task.dueDate)}'
                              : DateFormatter.formatDate(task.dueDate),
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
              if (task.assignedTo != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    UserAvatar(
                      name: task.assignedTo!.name,
                      imageUrl: task.assignedTo!.profileImage,
                      radius: 12,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        task.assignedTo!.name,
                        style: theme.textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
