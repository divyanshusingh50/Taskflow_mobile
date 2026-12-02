import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow_mobile/app/route_paths.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';
import 'package:taskflow_mobile/core/utils/date_formatter.dart';
import 'package:taskflow_mobile/core/widgets/state_views.dart';
import 'package:taskflow_mobile/core/widgets/status_priority_chips.dart';
import 'package:taskflow_mobile/core/widgets/user_avatar.dart';
import 'package:taskflow_mobile/features/tasks/data/models/task_model.dart';
import 'package:taskflow_mobile/features/tasks/presentation/bloc/kanban_bloc.dart';

class KanbanBoardPage extends StatefulWidget {
  const KanbanBoardPage({super.key, this.projectId});

  final String? projectId;

  @override
  State<KanbanBoardPage> createState() => _KanbanBoardPageState();
}

class _KanbanBoardPageState extends State<KanbanBoardPage> {
  @override
  void initState() {
    super.initState();
    context
        .read<KanbanBloc>()
        .add(KanbanRequested(projectId: widget.projectId));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kanban Board'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: () => context
                .read<KanbanBloc>()
                .add(KanbanRequested(projectId: widget.projectId)),
          ),
        ],
      ),
      body: BlocConsumer<KanbanBloc, KanbanState>(
        listener: (context, state) {
          if (state.errorMessage != null && state.tasks.isNotEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!),
                backgroundColor: AppColors.error,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state.status == KanbanLoadStatus.loading) {
            return const AppLoader(message: 'Loading board...');
          }
          if (state.status == KanbanLoadStatus.failure) {
            return ErrorStateView(
              message: state.errorMessage ?? 'Unable to load Kanban board.',
              onRetry: () => context
                  .read<KanbanBloc>()
                  .add(KanbanRequested(projectId: widget.projectId)),
            );
          }
          if (state.status == KanbanLoadStatus.empty) {
            return const EmptyStateView(
              title: 'No tasks on board',
              message:
                  'Tasks you create or are assigned to will appear across workflow stages.',
              icon: Icons.view_kanban_outlined,
            );
          }

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _KanbanColumn(
                  title: 'To do',
                  status: TaskStatus.todo,
                  accentColor: AppColors.todo,
                  tasks: state.tasksFor(TaskStatus.todo),
                ),
                const SizedBox(width: 12),
                _KanbanColumn(
                  title: 'In progress',
                  status: TaskStatus.inProgress,
                  accentColor: AppColors.inProgress,
                  tasks: state.tasksFor(TaskStatus.inProgress),
                ),
                const SizedBox(width: 12),
                _KanbanColumn(
                  title: 'Completed',
                  status: TaskStatus.completed,
                  accentColor: AppColors.completed,
                  tasks: state.tasksFor(TaskStatus.completed),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _KanbanColumn extends StatelessWidget {
  const _KanbanColumn({
    required this.title,
    required this.status,
    required this.accentColor,
    required this.tasks,
  });

  final String title;
  final TaskStatus status;
  final Color accentColor;
  final List<TaskModel> tasks;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DragTarget<TaskModel>(
      onWillAcceptWithDetails: (details) => details.data.status != status,
      onAcceptWithDetails: (details) {
        context.read<KanbanBloc>().add(
              KanbanTaskMoved(
                taskId: details.data.id,
                targetStatus: status,
              ),
            );
      },
      builder: (context, candidateData, _) {
        final isHighlighted = candidateData.isNotEmpty;
        final isDark = theme.brightness == Brightness.dark;
        return Container(
          width: 280,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isHighlighted
                ? accentColor.withValues(alpha: 0.1)
                : (isDark ? AppColors.cardDark : AppColors.primaryLight),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isHighlighted
                  ? accentColor
                  : (isDark ? AppColors.borderDark : AppColors.border),
              width: isHighlighted ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: accentColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Chip(label: Text('${tasks.length}')),
                ],
              ),
              const SizedBox(height: 12),
              if (tasks.isEmpty)
                Container(
                  height: 100,
                  alignment: Alignment.center,
                  child: Text(
                    'Drop task here',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: tasks.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final task = tasks[index];
                    return LongPressDraggable<TaskModel>(
                      data: task,
                      feedback: Material(
                        elevation: 6,
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          width: 256,
                          child: _KanbanTaskCard(task: task),
                        ),
                      ),
                      childWhenDragging: Opacity(
                        opacity: 0.4,
                        child: _KanbanTaskCard(task: task),
                      ),
                      child: InkWell(
                        onTap: () => context.push(RoutePaths.taskDetails(task.id)),
                        child: _KanbanTaskCard(task: task),
                      ),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}

class _KanbanTaskCard extends StatelessWidget {
  const _KanbanTaskCard({required this.task});

  final TaskModel task;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              task.title,
              style: const TextStyle(fontWeight: FontWeight.w600),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                PriorityChip(priority: task.priority),
                const Spacer(),
                if (task.assignedTo != null)
                  UserAvatar(
                    name: task.assignedTo!.name,
                    imageUrl: task.assignedTo!.profileImage,
                    radius: 12,
                  ),
              ],
            ),
            if (task.dueDate != null) ...[
              const SizedBox(height: 8),
              Text(
                DateFormatter.formatDate(task.dueDate),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: task.isOverdue ? AppColors.overdue : null,
                    ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
