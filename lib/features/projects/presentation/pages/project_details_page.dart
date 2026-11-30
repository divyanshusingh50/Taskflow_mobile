import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow_mobile/app/route_paths.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';
import 'package:taskflow_mobile/core/utils/color_utils.dart';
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

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.watch<AuthBloc>().currentUser?.id ?? '';

    return BlocConsumer<ProjectDetailsBloc, ProjectDetailsState>(
      listener: (context, state) {
        if (state.status == ProjectDetailsStatus.archived) {
          context
              .read<ProjectsBloc>()
              .add(const ProjectsRequested(refresh: true));
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Project archived')),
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
        final canManage = project?.canManage(currentUserId) ?? false;

        return DefaultTabController(
          length: 3,
          child: Scaffold(
            appBar: AppBar(
              title: Text(project?.name ?? 'Project Details'),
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
                    ],
                  ),
              ],
              bottom: project == null
                  ? null
                  : const TabBar(
                      tabs: [
                        Tab(text: 'Overview'),
                        Tab(text: 'Tasks'),
                        Tab(text: 'Members'),
                      ],
                    ),
            ),
            floatingActionButton: project == null
                ? null
                : FloatingActionButton.extended(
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
                    icon: const Icon(Icons.add_task),
                    label: const Text('Add Task'),
                  ),
            body: () {
              if (state.status == ProjectDetailsStatus.loading &&
                  project == null) {
                return const AppLoader(message: 'Loading project...');
              }
              if (state.status == ProjectDetailsStatus.failure &&
                  project == null) {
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

              final swatch = ColorUtils.fromHex(project.color);
              final total = project.taskCount ?? state.tasks.length;
              final completed = project.completedTaskCount ??
                  state.tasks
                      .where((t) => t.status == TaskStatus.completed)
                      .length;
              final open = (total - completed).clamp(0, total);
              final progress = total > 0 ? completed / total : 0.0;

              return TabBarView(
                children: [
                  // Overview Tab
                  RefreshIndicator(
                    onRefresh: () async {
                      context
                          .read<ProjectDetailsBloc>()
                          .add(ProjectDetailsRequested(widget.projectId));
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
                                Row(
                                  children: [
                                    Container(
                                      width: 16,
                                      height: 16,
                                      decoration: BoxDecoration(
                                        color: swatch,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        project.name,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge
                                            ?.copyWith(
                                                fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                    Chip(label: Text(project.status.label)),
                                  ],
                                ),
                                if (project.description != null &&
                                    project.description!.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Text(project.description!),
                                ],
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    UserAvatar(
                                      name: project.owner.name,
                                      imageUrl: project.owner.profileImage,
                                      radius: 14,
                                    ),
                                    const SizedBox(width: 8),
                                    Text('Owner: ${project.owner.name}'),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Progress',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceAround,
                                  children: [
                                    _StatItem(label: 'Total', value: '$total'),
                                    _StatItem(
                                      label: 'Completed',
                                      value: '$completed',
                                    ),
                                    _StatItem(label: 'Open', value: '$open'),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    minHeight: 8,
                                    color: swatch,
                                    backgroundColor:
                                        swatch.withValues(alpha: 0.16),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.timeline),
                            title: const Text('Project Activity'),
                            subtitle: const Text('View chronological timeline'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.push(
                              '${RoutePaths.activity}?projectId=${project.id}',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Tasks Tab
                  state.tasks.isEmpty
                      ? EmptyStateView(
                          title: 'No tasks yet',
                          message: 'Add the first task to this project.',
                          icon: Icons.check_box_outlined,
                          actionLabel: 'Add Task',
                          onAction: () => context.push(
                            '${RoutePaths.createTask}?projectId=${project.id}',
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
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
                                  context
                                      .read<ProjectDetailsBloc>()
                                      .add(ProjectDetailsRequested(project.id));
                                }
                              },
                            );
                          },
                        ),

                  // Members Tab
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      SectionHeader(
                        title: 'Members (${project.members.length})',
                        actionLabel: 'Manage',
                        onAction: () async {
                          await context.push(
                            RoutePaths.projectMembers(project.id),
                          );
                          if (context.mounted) {
                            context
                                .read<ProjectDetailsBloc>()
                                .add(ProjectDetailsRequested(project.id));
                          }
                        },
                      ),
                      const SizedBox(height: 8),
                      Card(
                        child: ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: project.members.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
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
                  ),
                ],
              );
            }(),
          ),
        );
      },
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
