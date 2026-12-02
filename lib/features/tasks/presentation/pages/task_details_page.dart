import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow_mobile/app/route_paths.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';
import 'package:taskflow_mobile/core/utils/date_formatter.dart';
import 'package:taskflow_mobile/core/utils/validators.dart';
import 'package:taskflow_mobile/core/widgets/state_views.dart';
import 'package:taskflow_mobile/core/widgets/status_priority_chips.dart';
import 'package:taskflow_mobile/core/widgets/user_avatar.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:taskflow_mobile/features/comments/presentation/bloc/comments_bloc.dart';
import 'package:taskflow_mobile/features/tasks/data/models/task_model.dart';
import 'package:taskflow_mobile/features/tasks/presentation/bloc/task_details_bloc.dart';
import 'package:taskflow_mobile/features/tasks/presentation/bloc/tasks_bloc.dart';

class TaskDetailsPage extends StatefulWidget {
  const TaskDetailsPage({super.key, required this.taskId});

  final String taskId;

  @override
  State<TaskDetailsPage> createState() => _TaskDetailsPageState();
}

class _TaskDetailsPageState extends State<TaskDetailsPage> {
  final _commentController = TextEditingController();
  int _selectedSection = 0; // 0 = Comments, 1 = History

  @override
  void initState() {
    super.initState();
    context.read<TaskDetailsBloc>().add(TaskDetailsRequested(widget.taskId));
    context.read<CommentsBloc>().add(CommentsRequested(widget.taskId));
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _confirmArchive(TaskModel task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete task'),
        content: Text('Delete "${task.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      context
          .read<TaskDetailsBloc>()
          .add(TaskArchiveRequested(widget.taskId));
    }
  }

  void _sendComment(String currentUserId) {
    final err = Validators.commentMessage(_commentController.text);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    context.read<CommentsBloc>().add(
          CommentAdded(
            taskId: widget.taskId,
            userId: currentUserId,
            message: _commentController.text.trim(),
          ),
        );
    _commentController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = context.watch<AuthBloc>().currentUser;
    final currentUserId = currentUser?.id ?? '';
    final isAdmin = currentUser?.isAdmin ?? false;

    return BlocConsumer<TaskDetailsBloc, TaskDetailsState>(
      listener: (context, state) {
        if (state.status == TaskDetailsStatus.archived) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Task deleted')),
          );
          context.pop(true);
        } else if (state.errorMessage != null && state.task != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!),
              backgroundColor: AppColors.error,
            ),
          );
        }
      },
      builder: (context, state) {
        final task = state.task;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Task details'),
            actions: [
              if (task != null) ...[
                if (isAdmin)
                  IconButton(
                    tooltip: 'Edit task',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () async {
                      final edited = await context
                          .push<bool>(RoutePaths.editTask(task.id));
                      if (edited == true && context.mounted) {
                        context
                            .read<TaskDetailsBloc>()
                            .add(TaskDetailsRequested(task.id));
                      }
                    },
                  ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'activity') {
                      context.push('${RoutePaths.activity}?taskId=${task.id}');
                    } else if (value == 'delete' && isAdmin) {
                      _confirmArchive(task);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'activity',
                      child: Text('Full activity log'),
                    ),
                    if (isAdmin)
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          'Delete task',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
          body: () {
            if (state.status == TaskDetailsStatus.loading && task == null) {
              return const AppLoader(message: 'Loading task...');
            }
            if (state.status == TaskDetailsStatus.failure && task == null) {
              if (state.isNotFound) {
                return EmptyStateView(
                  title: 'Task unavailable',
                  message:
                      'This task does not exist or you no longer have access to it.',
                  icon: Icons.assignment_late_outlined,
                  actionLabel: 'Back to Tasks',
                  onAction: () {
                    context
                        .read<TasksBloc>()
                        .add(const TasksRequested(refresh: true));
                    context.go(RoutePaths.tasks);
                  },
                );
              }
              return ErrorStateView(
                message: state.errorMessage ?? 'Unable to load task.',
                onRetry: () => context
                    .read<TaskDetailsBloc>()
                    .add(TaskDetailsRequested(widget.taskId)),
              );
            }
            if (task == null) {
              return const EmptyStateView(
                title: 'Task not found',
                message: 'This task may have been archived or removed.',
              );
            }

            final isUpdating = state.status == TaskDetailsStatus.updating;

            return RefreshIndicator(
              onRefresh: () async {
                context
                    .read<TaskDetailsBloc>()
                    .add(TaskDetailsRequested(widget.taskId));
                context
                    .read<CommentsBloc>()
                    .add(CommentsRequested(widget.taskId));
              },
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    task.title,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      PriorityChip(priority: task.priority),
                      StatusChip(status: task.status),
                      ...task.tags.map(
                        (t) => Chip(
                          label: Text(t),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _InfoRow(label: 'Project', value: task.project.name),
                          const Divider(height: 18),
                          _InfoRow(
                            label: 'Created by',
                            value: task.createdBy.name,
                          ),
                          const Divider(height: 18),
                          _InfoRow(
                            label: 'Assignee',
                            value: task.assignedTo?.name ?? 'Unassigned',
                          ),
                          const Divider(height: 18),
                          _InfoRow(
                            label: 'Due date',
                            value: task.dueDate != null
                                ? DateFormatter.formatDate(task.dueDate)
                                : '—',
                            valueColor:
                                task.isOverdue ? AppColors.overdue : null,
                          ),
                          const Divider(height: 18),
                          _InfoRow(
                            label: 'Completed',
                            value: task.completedAt != null
                                ? DateFormatter.formatDate(task.completedAt)
                                : '—',
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (task.description != null &&
                      task.description!.trim().isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Description',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 8),
                            Text(task.description!),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Workflow & Assignment',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<TaskStatus>(
                            initialValue: task.status == TaskStatus.unknown
                                ? TaskStatus.todo
                                : task.status,
                            decoration:
                                const InputDecoration(labelText: 'Status'),
                            items: const [
                              DropdownMenuItem(
                                value: TaskStatus.todo,
                                child: Text('To do'),
                              ),
                              DropdownMenuItem(
                                value: TaskStatus.inProgress,
                                child: Text('In progress'),
                              ),
                              DropdownMenuItem(
                                value: TaskStatus.completed,
                                child: Text('Completed'),
                              ),
                            ],
                            onChanged: isUpdating
                                ? null
                                : (value) {
                                    if (value != null &&
                                        value != task.status) {
                                      context.read<TaskDetailsBloc>().add(
                                            TaskStatusUpdated(
                                              taskId: task.id,
                                              status: value,
                                              actorUserId: currentUserId,
                                            ),
                                          );
                                    }
                                  },
                          ),
                          if (isAdmin) ...[
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String?>(
                              initialValue: state.assignableUsers.any(
                                (u) => u.id == task.assignedTo?.id,
                              )
                                  ? task.assignedTo?.id
                                  : null,
                              decoration: const InputDecoration(
                                labelText: 'Assignee',
                              ),
                              items: [
                                const DropdownMenuItem(
                                  value: null,
                                  child: Text('Unassigned'),
                                ),
                                ...state.assignableUsers.map(
                                  (u) => DropdownMenuItem(
                                    value: u.id,
                                    child: Text(u.name),
                                  ),
                                ),
                              ],
                              onChanged: isUpdating
                                  ? null
                                  : (value) {
                                      context.read<TaskDetailsBloc>().add(
                                            TaskAssigneeUpdated(
                                              taskId: task.id,
                                              assignedTo: value,
                                              actorUserId: currentUserId,
                                            ),
                                          );
                                    },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  BlocBuilder<CommentsBloc, CommentsState>(
                    builder: (context, commentState) {
                      return Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppColors.cardDark
                              : AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                    ? AppColors.borderDark
                                    : AppColors.border,
                          ),
                        ),
                        child: Row(
                          children: [
                            _SectionTab(
                              label: 'Comments (${commentState.comments.length})',
                              selected: _selectedSection == 0,
                              onTap: () => setState(() => _selectedSection = 0),
                            ),
                            _SectionTab(
                              label: 'History (${state.activities.length})',
                              selected: _selectedSection == 1,
                              onTap: () => setState(() => _selectedSection = 1),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  if (_selectedSection == 0)
                    BlocConsumer<CommentsBloc, CommentsState>(
                      listener: (context, commentState) {
                        if (commentState.errorMessage != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(commentState.errorMessage!),
                              backgroundColor: AppColors.error,
                            ),
                          );
                        }
                      },
                      builder: (context, commentState) {
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              children: [
                                if (commentState.status ==
                                        CommentsStatus.loading &&
                                    commentState.comments.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.all(16),
                                    child: CircularProgressIndicator(),
                                  )
                                else if (commentState.comments.isEmpty)
                                  const Padding(
                                    padding:
                                        EdgeInsets.symmetric(vertical: 16),
                                    child: Text(
                                      'No comments yet. Start the discussion!',
                                    ),
                                  )
                                else
                                  ListView.separated(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: commentState.comments.length,
                                    separatorBuilder: (_, _) => const Divider(),
                                    itemBuilder: (context, index) {
                                      final c = commentState.comments[index];
                                      return ListTile(
                                        contentPadding: EdgeInsets.zero,
                                        leading: UserAvatar(
                                          name: c.user.name,
                                          imageUrl: c.user.profileImage,
                                          radius: 16,
                                        ),
                                        title: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                c.user.name,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              DateFormatter.formatTimeAgo(
                                                c.createdAt,
                                              ),
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall,
                                            ),
                                          ],
                                        ),
                                        subtitle: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const SizedBox(height: 4),
                                            Text(c.message),
                                            if (c.isEdited)
                                              Text(
                                                '(edited)',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall,
                                              ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                const Divider(),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _commentController,
                                        minLines: 1,
                                        maxLines: 3,
                                        decoration: const InputDecoration(
                                          hintText: 'Write a comment...',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton.filled(
                                      tooltip: 'Send comment',
                                      onPressed: commentState.status ==
                                              CommentsStatus.submitting
                                          ? null
                                          : () => _sendComment(currentUserId),
                                      icon: const Icon(Icons.send),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    )
                  else if (state.activities.isEmpty)
                    const EmptyStateView(
                      title: 'No task history yet',
                      message: 'Changes to this task will appear here.',
                      icon: Icons.history,
                    )
                  else
                    Card(
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: state.activities.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final log = state.activities[index];
                          return ListTile(
                            leading: UserAvatar(
                              name: log.user.name,
                              imageUrl: log.user.profileImage,
                              radius: 16,
                            ),
                            title: Text(log.description),
                            subtitle: Text(
                              '${log.user.name} • ${DateFormatter.formatTimeAgo(log.createdAt)}',
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          }(),
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: valueColor,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _SectionTab extends StatelessWidget {
  const _SectionTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected
                  ? AppColors.bg
                  : (isDark ? AppColors.muted : AppColors.dark),
            ),
          ),
        ),
      ),
    );
  }
}
