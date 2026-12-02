import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow_mobile/app/route_paths.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';
import 'package:taskflow_mobile/core/utils/date_formatter.dart';
import 'package:taskflow_mobile/core/widgets/state_views.dart';
import 'package:taskflow_mobile/core/widgets/user_avatar.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:taskflow_mobile/features/projects/data/models/project_model.dart';
import 'package:taskflow_mobile/features/projects/presentation/bloc/project_details_bloc.dart';
import 'package:taskflow_mobile/features/projects/presentation/bloc/projects_bloc.dart';
import 'package:taskflow_mobile/features/projects/presentation/widgets/member_tile.dart';
import 'package:taskflow_mobile/features/tasks/presentation/widgets/task_card.dart';

class ProjectDetailsPage extends StatefulWidget {
  const ProjectDetailsPage({super.key, required this.projectId});

  final String projectId;

  @override
  State<ProjectDetailsPage> createState() => _ProjectDetailsPageState();
}

class _ProjectDetailsPageState extends State<ProjectDetailsPage> {
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    context
        .read<ProjectDetailsBloc>()
        .add(ProjectDetailsRequested(widget.projectId));
  }

  Future<void> _confirmArchive(ProjectModel project) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Archive project'),
        content: Text('Archive "${project.name}"?'),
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
          .read<ProjectDetailsBloc>()
          .add(ProjectArchiveRequested(widget.projectId));
    }
  }

  Future<void> _confirmDelete(ProjectModel project) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete project'),
        content: Text('Permanently delete "${project.name}"?'),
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
          .read<ProjectDetailsBloc>()
          .add(ProjectDeleteRequested(widget.projectId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = context.watch<AuthBloc>().currentUser;
    final isAdmin = currentUser?.isAdmin ?? false;

    return BlocConsumer<ProjectDetailsBloc, ProjectDetailsState>(
      listener: (context, state) {
        if (state.status == ProjectDetailsStatus.archived ||
            state.status == ProjectDetailsStatus.deleted) {
          context
              .read<ProjectsBloc>()
              .add(const ProjectsRequested(refresh: true));
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                state.status == ProjectDetailsStatus.deleted
                    ? 'Project deleted'
                    : 'Project archived',
              ),
            ),
          );
          context.pop();
        } else if (state.errorMessage != null && state.project != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!),
              backgroundColor: AppColors.error,
            ),
          );
        }
      },
      builder: (context, state) {
        final project = state.project;
        final canManage = isAdmin;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Project details'),
            actions: [
              if (project != null)
                IconButton(
                  tooltip: 'Kanban Board',
                  icon: const Icon(Icons.view_kanban_outlined),
                  onPressed: () => context.push(
                    RoutePaths.kanbanBoard(projectId: project.id),
                  ),
                ),
              if (project != null && canManage)
                PopupMenuButton<String>(
                  onSelected: (value) async {
                    if (value == 'edit') {
                      final updated = await context.push<bool>(
                        RoutePaths.editProject(project.id),
                      );
                      if (updated == true && context.mounted) {
                        context
                            .read<ProjectDetailsBloc>()
                            .add(ProjectDetailsRequested(project.id));
                      }
                    } else if (value == 'archive') {
                      _confirmArchive(project);
                    } else if (value == 'delete') {
                      _confirmDelete(project);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit project'),
                    ),
                    if (project.status != ProjectStatus.archived)
                      const PopupMenuItem(
                        value: 'archive',
                        child: Text('Archive project'),
                      ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        'Delete project',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          floatingActionButton: project == null || !isAdmin
              ? null
              : SizedBox(
                  width: 52,
                  height: 52,
                  child: FloatingActionButton(
                    heroTag: 'project_details_fab_${project.id}',
                    tooltip: 'Add Task',
                    onPressed: () async {
                      final created = await context.push<bool>(
                        '${RoutePaths.createTask}?projectId=${project.id}',
                      );
                      if (created == true && context.mounted) {
                        context
                            .read<ProjectDetailsBloc>()
                            .add(ProjectDetailsRequested(project.id));
                      }
                    },
                    child: const Icon(Icons.add),
                  ),
                ),
          body: () {
            if (state.status == ProjectDetailsStatus.loading &&
                project == null) {
              return const AppLoader(message: 'Loading project...');
            }
            if (state.status == ProjectDetailsStatus.failure &&
                project == null) {
              if (state.isNotFound) {
                return EmptyStateView(
                  title: 'Project unavailable',
                  message:
                      'This project does not exist or you no longer have access to it.',
                  icon: Icons.folder_off_outlined,
                  actionLabel: 'Back to Projects',
                  onAction: () {
                    context
                        .read<ProjectsBloc>()
                        .add(const ProjectsRequested(refresh: true));
                    context.go(RoutePaths.projects);
                  },
                );
              }
              return ErrorStateView(
                message: state.errorMessage ?? 'Unable to load project.',
                onRetry: () => context
                    .read<ProjectDetailsBloc>()
                    .add(ProjectDetailsRequested(widget.projectId)),
              );
            }
            if (project == null) {
              return const EmptyStateView(
                title: 'Project not found',
                message: 'This project may have been removed.',
              );
            }

            final total = project.taskCount ?? state.tasks.length;
            final completed = project.completedTaskCount ??
                state.tasks
                    .where((t) => t.status == TaskStatus.completed)
                    .length;
            final open = (total - completed).clamp(0, total);
            final progress = total > 0 ? completed / total : 0.0;

            return RefreshIndicator(
              onRefresh: () async {
                context
                    .read<ProjectDetailsBloc>()
                    .add(ProjectDetailsRequested(widget.projectId));
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          project.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (project.description != null &&
                            project.description!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            project.description!,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 13,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 7,
                            color: Colors.white,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.28),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${(progress * 100).round()}% complete',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '$completed / $total tasks',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _StatTile(
                          label: 'Total',
                          value: '$total',
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatTile(
                          label: 'Open',
                          value: '$open',
                          color: AppColors.priorityMedium,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatTile(
                          label: 'Done',
                          value: '$completed',
                          color: AppColors.completed,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.cardDark
                          : AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppColors.borderDark
                            : AppColors.border,
                      ),
                    ),
                    child: Row(
                      children: [
                        _SegmentTab(
                          label: 'Tasks',
                          selected: _selectedTab == 0,
                          onTap: () => setState(() => _selectedTab = 0),
                        ),
                        _SegmentTab(
                          label: 'Members',
                          selected: _selectedTab == 1,
                          onTap: () => setState(() => _selectedTab = 1),
                        ),
                        _SegmentTab(
                          label: 'Activity',
                          selected: _selectedTab == 2,
                          onTap: () => setState(() => _selectedTab = 2),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (_selectedTab == 0)
                    state.tasks.isEmpty
                        ? EmptyStateView(
                            title: 'No tasks yet',
                            message: isAdmin
                                ? 'Add a task to this project to see it here.'
                                : 'No tasks created by or assigned to you in this project yet.',
                            icon: Icons.check_box_outlined,
                            actionLabel: isAdmin ? 'Add Task' : null,
                            onAction: isAdmin
                                ? () => context.push(
                                      '${RoutePaths.createTask}?projectId=${project.id}',
                                    )
                                : null,
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: state.tasks.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final task = state.tasks[index];
                              return TaskCard(
                                task: task,
                                onTap: () async {
                                  await context
                                      .push(RoutePaths.taskDetails(task.id));
                                  if (context.mounted) {
                                    context.read<ProjectDetailsBloc>().add(
                                          ProjectDetailsRequested(project.id),
                                        );
                                  }
                                },
                              );
                            },
                          )
                  else if (_selectedTab == 1)
                    Column(
                      children: [
                        SectionHeader(
                          title: 'Members (${project.members.length})',
                          actionLabel: isAdmin ? 'Manage' : null,
                          onAction: isAdmin
                              ? () async {
                                  await context.push(
                                    RoutePaths.projectMembers(project.id),
                                  );
                                  if (context.mounted) {
                                    context
                                        .read<ProjectDetailsBloc>()
                                        .add(ProjectDetailsRequested(project.id));
                                  }
                                }
                              : null,
                        ),
                        const SizedBox(height: 8),
                        Card(
                          child: ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: project.members.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final member = project.members[index];
                              return MemberTile(
                                member: member,
                                isOwner: project.isOwner(member.user.id),
                              );
                            },
                          ),
                        ),
                      ],
                    )
                  else
                    Column(
                      children: [
                        SectionHeader(
                          title: 'Project Activity',
                          actionLabel: 'View all',
                          onAction: () => context.push(
                            '${RoutePaths.activity}?projectId=${project.id}',
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (state.activities.isEmpty)
                          const EmptyStateView(
                            title: 'No project activity yet',
                            message:
                                'Updates to this project and its tasks will appear here.',
                            icon: Icons.history,
                          )
                        else
                          Card(
                            child: ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: state.activities.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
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
                ],
              ),
            );
          }(),
        );
      },
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  const _SegmentTab({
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
