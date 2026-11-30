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
import 'package:taskflow_mobile/features/comments/data/models/comment_model.dart';
import 'package:taskflow_mobile/features/comments/presentation/bloc/comments_bloc.dart';
import 'package:taskflow_mobile/features/tasks/data/models/task_model.dart';
import 'package:taskflow_mobile/features/tasks/presentation/bloc/task_details_bloc.dart';

class TaskDetailsPage extends StatefulWidget {
  const TaskDetailsPage({super.key, required this.taskId});

  final String taskId;

  @override
  State<TaskDetailsPage> createState() => _TaskDetailsPageState();
}

class _TaskDetailsPageState extends State<TaskDetailsPage> {
  final _commentController = TextEditingController();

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
        title: const Text('Archive task'),
        content: Text('Archive "${task.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Archive'),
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

  Future<void> _editComment(CommentModel comment) async {
    final controller = TextEditingController(text: comment.message);
    final updatedText = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit comment'),
        content: TextField(
          controller: controller,
          maxLines: 4,
          decoration: const InputDecoration(hintText: 'Update your comment'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final err = Validators.commentMessage(controller.text);
              if (err == null) {
                Navigator.of(context).pop(controller.text.trim());
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (updatedText != null && mounted) {
      context.read<CommentsBloc>().add(
            CommentEdited(commentId: comment.id, message: updatedText),
          );
    }
  }

  void _sendComment() {
    final err = Validators.commentMessage(_commentController.text);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    context.read<CommentsBloc>().add(
          CommentAdded(
            taskId: widget.taskId,
            message: _commentController.text.trim(),
          ),
        );
    _commentController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.watch<AuthBloc>().currentUser?.id ?? '';

    return BlocConsumer<TaskDetailsBloc, TaskDetailsState>(
      listener: (context, state) {
        if (state.status == TaskDetailsStatus.archived) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Task archived')),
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
            title: const Text('Task Details'),
            actions: [
              if (task != null) ...[
                IconButton(
                  tooltip: 'Edit task',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () async {
                    final edited =
                        await context.push<bool>(RoutePaths.editTask(task.id));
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
                    } else if (value == 'archive') {
                      _confirmArchive(task);
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'activity',
                      child: Text('View activity'),
                    ),
                    PopupMenuItem(
                      value: 'archive',
                      child: Text(
                        'Archive task',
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
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            task.project.name,
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(color: AppColors.primary),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            task.title,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              StatusChip(status: task.status),
                              PriorityChip(priority: task.priority),
                            ],
                          ),
                          if (task.description != null &&
                              task.description!.trim().isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Text(task.description!),
                          ],
                          if (task.tags.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: task.tags
                                  .map(
                                    (t) => Chip(
                                      label: Text('#$t'),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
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
                                .titleMedium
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
                                            ),
                                          );
                                    }
                                  },
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String?>(
                            initialValue: state.projectMembers.any(
                              (m) => m.user.id == task.assignedTo?.id,
                            )
                                ? task.assignedTo?.id
                                : null,
                            decoration:
                                const InputDecoration(labelText: 'Assignee'),
                            items: [
                              const DropdownMenuItem(
                                value: null,
                                child: Text('Unassigned'),
                              ),
                              ...state.projectMembers.map(
                                (m) => DropdownMenuItem(
                                  value: m.user.id,
                                  child: Text(m.user.name),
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
                                          ),
                                        );
                                  },
                          ),
                          const SizedBox(height: 12),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: UserAvatar(
                              name: task.createdBy.name,
                              imageUrl: task.createdBy.profileImage,
                              radius: 16,
                            ),
                            title: Text('Created by ${task.createdBy.name}'),
                            subtitle: Text(
                              DateFormatter.formatDateTime(task.createdAt),
                            ),
                          ),
                          if (task.dueDate != null)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                Icons.event_outlined,
                                color: task.isOverdue
                                    ? AppColors.overdue
                                    : null,
                              ),
                              title: Text(
                                'Due ${DateFormatter.formatDateTime(task.dueDate)}',
                                style: TextStyle(
                                  color: task.isOverdue
                                      ? AppColors.overdue
                                      : null,
                                ),
                              ),
                            ),
                          if (task.completedAt != null)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                Icons.check_circle_outline,
                                color: AppColors.completed,
                              ),
                              title: Text(
                                'Completed ${DateFormatter.formatDateTime(task.completedAt)}',
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const SectionHeader(title: 'Comments'),
                  const SizedBox(height: 8),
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
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: Text('No comments yet. Start the discussion!'),
                                )
                              else
                                ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: commentState.comments.length,
                                  separatorBuilder: (_, _) => const Divider(),
                                  itemBuilder: (context, index) {
                                    final c = commentState.comments[index];
                                    final isOwn = c.user.id == currentUserId;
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
                                      trailing: isOwn
                                          ? PopupMenuButton<String>(
                                              onSelected: (v) {
                                                if (v == 'edit') {
                                                  _editComment(c);
                                                } else if (v == 'delete') {
                                                  context
                                                      .read<CommentsBloc>()
                                                      .add(CommentDeleted(c.id));
                                                }
                                              },
                                              itemBuilder: (_) => const [
                                                PopupMenuItem(
                                                  value: 'edit',
                                                  child: Text('Edit'),
                                                ),
                                                PopupMenuItem(
                                                  value: 'delete',
                                                  child: Text(
                                                    'Delete',
                                                    style: TextStyle(
                                                      color: Colors.red,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            )
                                          : null,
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
                                        : _sendComment,
                                    icon: const Icon(Icons.send),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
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
