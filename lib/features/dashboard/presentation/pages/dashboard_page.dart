import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow_mobile/app/route_paths.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';
import 'package:taskflow_mobile/core/utils/date_formatter.dart';
import 'package:taskflow_mobile/core/widgets/app_button.dart';
import 'package:taskflow_mobile/core/widgets/state_views.dart';
import 'package:taskflow_mobile/core/widgets/user_avatar.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:taskflow_mobile/features/dashboard/data/models/dashboard_models.dart';
import 'package:taskflow_mobile/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:taskflow_mobile/features/dashboard/presentation/widgets/dashboard_charts.dart';
import 'package:taskflow_mobile/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:taskflow_mobile/features/projects/presentation/widgets/project_card.dart';
import 'package:taskflow_mobile/features/tasks/presentation/widgets/task_card.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  @override
  void initState() {
    super.initState();
    context.read<DashboardBloc>().add(const DashboardRequested());
    if (context.read<AuthBloc>().currentUser != null) {
      context
          .read<NotificationsBloc>()
          .add(const NotificationUnreadCountRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().currentUser;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            if (user != null) ...[
              UserAvatar(
                name: user.name,
                imageUrl: user.profileImage,
                radius: 18,
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user != null ? 'Hi, ${user.name.split(' ').first}' : 'TaskFlow',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    (user != null && user.displayOrganisationName.isNotEmpty)
                        ? user.displayOrganisationName
                        : 'Workspace overview',
                    style: Theme.of(context).textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Analytics',
            icon: const Icon(Icons.insights_outlined),
            onPressed: () => context.push(RoutePaths.analytics),
          ),
          BlocBuilder<NotificationsBloc, NotificationsState>(
            buildWhen: (prev, curr) => prev.unreadCount != curr.unreadCount,
            builder: (context, notifState) {
              return IconButton(
                tooltip: 'Notifications',
                icon: Badge.count(
                  isLabelVisible: notifState.unreadCount > 0,
                  count: notifState.unreadCount,
                  child: const Icon(Icons.notifications_outlined),
                ),
                onPressed: () => context.go(RoutePaths.notifications),
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<DashboardBloc, DashboardState>(
        builder: (context, state) {
          if (state.status == DashboardStatus.loading &&
              state.summary == null) {
            return const AppLoader(message: 'Loading dashboard...');
          }
          if (state.status == DashboardStatus.failure &&
              state.summary == null) {
            return ErrorStateView(
              message: state.errorMessage ?? 'Unable to load dashboard.',
              onRetry: () =>
                  context.read<DashboardBloc>().add(const DashboardRequested()),
            );
          }

          final summary = state.summary;
          if (summary == null) {
            return const AppLoader();
          }

          final isCompletelyEmpty = summary.totalTasks == 0 &&
              summary.recentProjects.isEmpty &&
              summary.upcomingTasks.isEmpty;

          return RefreshIndicator(
            onRefresh: () async {
              context
                  .read<DashboardBloc>()
                  .add(const DashboardRequested(refresh: true));
              if (context.read<AuthBloc>().currentUser != null) {
                context
                    .read<NotificationsBloc>()
                    .add(const NotificationUnreadCountRequested());
              }
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (isCompletelyEmpty) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.rocket_launch_outlined,
                            size: 44,
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Get started with TaskFlow',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            (user?.isAdmin ?? false)
                                ? 'Create your first project or task to start tracking progress.'
                                : 'Projects and tasks assigned to your team will appear here.',
                            textAlign: TextAlign.center,
                          ),
                          if (user?.isAdmin ?? false) ...[
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: PrimaryButton(
                                    label: 'New Project',
                                    onPressed: () =>
                                        context.push(RoutePaths.createProject),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: SecondaryButton(
                                    label: 'New Task',
                                    onPressed: () =>
                                        context.push(RoutePaths.createTask),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.75,
                  children: [
                    _SummaryCard(
                      label: 'Total Tasks',
                      value: '${summary.totalTasks}',
                      color: AppColors.primary,
                      icon: Icons.assignment_outlined,
                    ),
                    _SummaryCard(
                      label: 'In Progress',
                      value: '${summary.inProgressTasks}',
                      color: AppColors.secondary,
                      icon: Icons.timelapse,
                    ),
                    _SummaryCard(
                      label: 'Completed',
                      value: '${summary.completedTasks}',
                      color: AppColors.completed,
                      icon: Icons.check_circle_outline,
                    ),
                    _SummaryCard(
                      label: 'Overdue',
                      value: '${summary.overdueTasks}',
                      color: AppColors.overdue,
                      icon: Icons.warning_amber_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Task Distribution',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              '${summary.completionRate.toStringAsFixed(0)}% complete',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.completed,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        StatusDonutChart(
                          distribution: summary.statusDistribution.isNotEmpty
                              ? summary.statusDistribution
                              : [
                                  TaskDistributionModel(
                                    label: 'To do',
                                    count: summary.todoTasks,
                                  ),
                                  TaskDistributionModel(
                                    label: 'In progress',
                                    count: summary.inProgressTasks,
                                  ),
                                  TaskDistributionModel(
                                    label: 'Completed',
                                    count: summary.completedTasks,
                                  ),
                                ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SectionHeader(
                  title: 'Recent Projects',
                  actionLabel: 'See all',
                  onAction: () => context.go(RoutePaths.projects),
                ),
                const SizedBox(height: 8),
                if (summary.recentProjects.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No recent projects.'),
                    ),
                  )
                else
                  ...summary.recentProjects.map(
                    (project) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ProjectCard(
                        project: project,
                        onTap: () => context
                            .push(RoutePaths.projectDetails(project.id)),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                SectionHeader(
                  title: 'Upcoming Tasks',
                  actionLabel: 'See all',
                  onAction: () => context.go(RoutePaths.tasks),
                ),
                const SizedBox(height: 8),
                if (summary.upcomingTasks.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No upcoming tasks.'),
                    ),
                  )
                else
                  ...summary.upcomingTasks.map(
                    (task) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TaskCard(
                        task: task,
                        onTap: () =>
                            context.push(RoutePaths.taskDetails(task.id)),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                SectionHeader(
                  title: 'Recent Activity',
                  actionLabel: 'View all',
                  onAction: () => context.push(RoutePaths.activity),
                ),
                const SizedBox(height: 8),
                if (summary.recentActivities.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No recent activity.'),
                    ),
                  )
                else
                  Card(
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: summary.recentActivities.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final activity = summary.recentActivities[index];
                        return ListTile(
                          leading: UserAvatar(
                            name: activity.user.name,
                            imageUrl: activity.user.profileImage,
                            radius: 16,
                          ),
                          title: Text(activity.description),
                          subtitle: Text(
                            DateFormatter.formatTimeAgo(activity.createdAt),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 16, color: color),
                ),
              ],
            ),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
