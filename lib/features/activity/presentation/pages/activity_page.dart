import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow_mobile/app/route_paths.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/utils/date_formatter.dart';
import 'package:taskflow_mobile/core/widgets/state_views.dart';
import 'package:taskflow_mobile/core/widgets/user_avatar.dart';
import 'package:taskflow_mobile/features/activity/data/models/activity_log_model.dart';
import 'package:taskflow_mobile/features/activity/presentation/bloc/activity_bloc.dart';

class ActivityPage extends StatefulWidget {
  const ActivityPage({super.key, this.projectId, this.taskId});

  final String? projectId;
  final String? taskId;

  @override
  State<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<ActivityPage> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    context.read<ActivityBloc>().add(
          ActivityRequested(projectId: widget.projectId, taskId: widget.taskId),
        );
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context.read<ActivityBloc>().add(const ActivityNextPageRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Activity Timeline')),
      body: Column(
        children: [
          BlocBuilder<ActivityBloc, ActivityState>(
            buildWhen: (prev, curr) =>
                prev.actionFilter != curr.actionFilter ||
                prev.entityTypeFilter != curr.entityTypeFilter,
            builder: (context, state) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: Row(
                      children: [
                        FilterChip(
                          label: const Text('All Actions'),
                          selected: state.actionFilter == null,
                          showCheckmark: false,
                          onSelected: (_) => context.read<ActivityBloc>().add(
                                ActivityRequested(
                                  projectId: widget.projectId,
                                  taskId: widget.taskId,
                                  entityType: state.entityTypeFilter,
                                ),
                              ),
                        ),
                        const SizedBox(width: 8),
                        ...[
                          ActivityAction.created,
                          ActivityAction.updated,
                          ActivityAction.statusChanged,
                          ActivityAction.completed,
                          ActivityAction.assigned,
                          ActivityAction.commented,
                        ].map(
                          (action) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              label: Text(action.label),
                              selected: state.actionFilter == action,
                              showCheckmark: false,
                              onSelected: (_) =>
                                  context.read<ActivityBloc>().add(
                                        ActivityRequested(
                                          projectId: widget.projectId,
                                          taskId: widget.taskId,
                                          action: action,
                                          entityType: state.entityTypeFilter,
                                        ),
                                      ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.projectId == null && widget.taskId == null)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: Row(
                        children: [
                          FilterChip(
                            label: const Text('All Entities'),
                            selected: state.entityTypeFilter == null,
                            showCheckmark: false,
                            onSelected: (_) => context.read<ActivityBloc>().add(
                                  ActivityRequested(
                                    action: state.actionFilter,
                                  ),
                                ),
                          ),
                          const SizedBox(width: 8),
                          ...[
                            ActivityEntityType.project,
                            ActivityEntityType.task,
                            ActivityEntityType.comment,
                            ActivityEntityType.member,
                          ].map(
                            (entity) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                label: Text(
                                  entity.name[0].toUpperCase() +
                                      entity.name.substring(1),
                                ),
                                selected: state.entityTypeFilter == entity,
                                showCheckmark: false,
                                onSelected: (_) =>
                                    context.read<ActivityBloc>().add(
                                          ActivityRequested(
                                            action: state.actionFilter,
                                            entityType: entity,
                                          ),
                                        ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
          Expanded(
            child: BlocBuilder<ActivityBloc, ActivityState>(
              builder: (context, state) {
                if (state.status == ActivityLoadStatus.loading &&
                    state.items.isEmpty) {
                  return const AppLoader(message: 'Loading activity...');
                }
                if (state.status == ActivityLoadStatus.failure &&
                    state.items.isEmpty) {
                  return ErrorStateView(
                    message: state.errorMessage ?? 'Unable to load activity.',
                    onRetry: () => context.read<ActivityBloc>().add(
                          ActivityRequested(
                            projectId: widget.projectId,
                            taskId: widget.taskId,
                          ),
                        ),
                  );
                }
                if (state.status == ActivityLoadStatus.empty ||
                    state.items.isEmpty) {
                  return const EmptyStateView(
                    title: 'No activity yet',
                    message: 'Project and task updates will appear here.',
                    icon: Icons.history,
                  );
                }

                final grouped = <String, List<ActivityLogModel>>{};
                for (final item in state.items) {
                  final day =
                      DateFormatter.formatActivityDayHeader(item.createdAt);
                  grouped.putIfAbsent(day, () => []).add(item);
                }
                final entries = grouped.entries.toList();

                return RefreshIndicator(
                  onRefresh: () async {
                    context.read<ActivityBloc>().add(
                          ActivityRequested(
                            projectId: widget.projectId,
                            taskId: widget.taskId,
                            action: state.actionFilter,
                            entityType: state.entityTypeFilter,
                            refresh: true,
                          ),
                        );
                  },
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: entries.length + (state.isLoadingMore ? 1 : 0),
                    itemBuilder: (context, idx) {
                      if (idx >= entries.length) {
                        return const PaginationLoader();
                      }
                      final day = entries[idx].key;
                      final logs = entries[idx].value;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              day,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          Card(
                            child: ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: logs.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, logIdx) {
                                final log = logs[logIdx];
                                final subtitleParts = <String>[
                                  log.user.name,
                                  if (log.projectSummary != null)
                                    log.projectSummary!.name,
                                  if (log.taskRef != null) log.taskRef!.title,
                                  DateFormatter.formatTime(log.createdAt),
                                ];
                                return ListTile(
                                  leading: UserAvatar(
                                    name: log.user.name,
                                    imageUrl: log.user.profileImage,
                                    radius: 18,
                                  ),
                                  title: Text(log.description),
                                  subtitle: Text(subtitleParts.join(' • ')),
                                  trailing:
                                      (log.taskId != null || log.projectId != null)
                                          ? const Icon(Icons.chevron_right)
                                          : null,
                                  onTap: () {
                                    if (log.taskId != null) {
                                      context.push(
                                        RoutePaths.taskDetails(log.taskId!),
                                      );
                                    } else if (log.projectId != null) {
                                      context.push(
                                        RoutePaths.projectDetails(
                                          log.projectId!,
                                        ),
                                      );
                                    }
                                  },
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
