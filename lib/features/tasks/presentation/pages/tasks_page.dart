import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow_mobile/app/route_paths.dart';
import 'package:taskflow_mobile/core/widgets/app_text_field.dart';
import 'package:taskflow_mobile/core/widgets/state_views.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:taskflow_mobile/features/projects/presentation/bloc/projects_bloc.dart';
import 'package:taskflow_mobile/features/tasks/presentation/bloc/tasks_bloc.dart';
import 'package:taskflow_mobile/features/tasks/presentation/widgets/filter_bottom_sheet.dart';
import 'package:taskflow_mobile/features/tasks/presentation/widgets/task_card.dart';

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    final tasksBloc = context.read<TasksBloc>();
    if (tasksBloc.state.status == TasksLoadStatus.initial) {
      tasksBloc.add(const TasksRequested());
    }
    final projectsBloc = context.read<ProjectsBloc>();
    if (projectsBloc.state.status == ProjectsLoadStatus.initial) {
      projectsBloc.add(const ProjectsRequested());
    }
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context.read<TasksBloc>().add(const TasksNextPageRequested());
    }
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) {
        context.read<TasksBloc>().add(TasksSearchChanged(query));
      }
    });
  }

  Future<void> _openFilterSheet() async {
    final tasksBloc = context.read<TasksBloc>();
    final projects = context.read<ProjectsBloc>().state.items;
    final result = await showModalBottomSheet<TaskFilterOptions>(
      context: context,
      isScrollControlled: true,
      builder: (_) => FilterBottomSheet(
        initialFilters: tasksBloc.state.filters,
        projects: projects,
      ),
    );
    if (result != null && mounted) {
      tasksBloc.add(TasksFiltersApplied(result));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().currentUser;
    final isAdmin = user?.isAdmin ?? false;
    final orgName = user?.displayOrganisationName ?? '';

    return Scaffold(
      appBar: AppBar(
        title: orgName.isEmpty
            ? const Text('My Tasks')
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('My Tasks'),
                  Text(
                    orgName,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
        actions: [
          IconButton(
            tooltip: 'Kanban Board',
            icon: const Icon(Icons.view_kanban_outlined),
            onPressed: () => context.push(RoutePaths.kanbanBoard()),
          ),
          BlocBuilder<TasksBloc, TasksState>(
            buildWhen: (prev, curr) =>
                prev.filters.hasActiveFilters != curr.filters.hasActiveFilters,
            builder: (context, state) {
              return IconButton(
                tooltip: 'Filters & Sort',
                icon: Badge(
                  isLabelVisible: state.filters.hasActiveFilters,
                  child: const Icon(Icons.tune),
                ),
                onPressed: _openFilterSheet,
              );
            },
          ),
        ],
      ),
      floatingActionButton: isAdmin
          ? SizedBox(
              width: 52,
              height: 52,
              child: FloatingActionButton(
                heroTag: 'tasks_fab',
                tooltip: 'New Task',
                onPressed: () async {
                  final created = await context.push<bool>(RoutePaths.createTask);
                  if (created == true && context.mounted) {
                    context
                        .read<TasksBloc>()
                        .add(const TasksRequested(refresh: true));
                  }
                },
                child: const Icon(Icons.add),
              ),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SearchField(
              controller: _searchController,
              hint: 'Search tasks...',
              onChanged: _onSearchChanged,
            ),
          ),
          BlocBuilder<TasksBloc, TasksState>(
            buildWhen: (prev, curr) => prev.quickTab != curr.quickTab,
            builder: (context, state) {
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    _QuickTabChip(
                      label: 'All',
                      selected: state.quickTab == TaskQuickTab.all,
                      onSelected: () => context
                          .read<TasksBloc>()
                          .add(const TasksQuickTabChanged(TaskQuickTab.all)),
                    ),
                    const SizedBox(width: 8),
                    _QuickTabChip(
                      label: 'To Do',
                      selected: state.quickTab == TaskQuickTab.todo,
                      onSelected: () => context
                          .read<TasksBloc>()
                          .add(const TasksQuickTabChanged(TaskQuickTab.todo)),
                    ),
                    const SizedBox(width: 8),
                    _QuickTabChip(
                      label: 'In Progress',
                      selected: state.quickTab == TaskQuickTab.inProgress,
                      onSelected: () => context.read<TasksBloc>().add(
                            const TasksQuickTabChanged(TaskQuickTab.inProgress),
                          ),
                    ),
                    const SizedBox(width: 8),
                    _QuickTabChip(
                      label: 'Done',
                      selected: state.quickTab == TaskQuickTab.completed,
                      onSelected: () => context.read<TasksBloc>().add(
                            const TasksQuickTabChanged(TaskQuickTab.completed),
                          ),
                    ),
                    const SizedBox(width: 8),
                    _QuickTabChip(
                      label: 'Overdue',
                      selected: state.quickTab == TaskQuickTab.overdue,
                      onSelected: () => context.read<TasksBloc>().add(
                            const TasksQuickTabChanged(TaskQuickTab.overdue),
                          ),
                    ),
                  ],
                ),
              );
            },
          ),
          Expanded(
            child: BlocConsumer<TasksBloc, TasksState>(
              listener: (context, state) {
                if (state.errorMessage != null && state.items.isNotEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(state.errorMessage!)),
                  );
                }
              },
              builder: (context, state) {
                if (state.status == TasksLoadStatus.loading &&
                    state.items.isEmpty) {
                  return const AppLoader(message: 'Loading tasks...');
                }
                if (state.status == TasksLoadStatus.failure &&
                    state.items.isEmpty) {
                  return ErrorStateView(
                    message: state.errorMessage ?? 'Unable to load tasks.',
                    onRetry: () =>
                        context.read<TasksBloc>().add(const TasksRequested()),
                  );
                }
                if (state.status == TasksLoadStatus.empty ||
                    state.items.isEmpty) {
                  return EmptyStateView(
                    title: 'No tasks found',
                    message: state.filters.hasActiveFilters
                        ? 'Try clearing your filters or search query.'
                        : (isAdmin
                            ? 'Create a task or have one assigned to you to get started.'
                            : 'No tasks created by or assigned to you yet.'),
                    icon: Icons.task_alt_outlined,
                    actionLabel: state.filters.hasActiveFilters
                        ? 'Clear Filters'
                        : (isAdmin ? 'Create Task' : null),
                    onAction: state.filters.hasActiveFilters || isAdmin
                        ? () {
                            if (state.filters.hasActiveFilters) {
                              context
                                  .read<TasksBloc>()
                                  .add(const TasksFiltersReset());
                            } else {
                              context.push(RoutePaths.createTask);
                            }
                          }
                        : null,
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    context
                        .read<TasksBloc>()
                        .add(const TasksRequested(refresh: true));
                  },
                  child: ListView.separated(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount:
                        state.items.length + (state.isLoadingMore ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      if (index >= state.items.length) {
                        return const PaginationLoader();
                      }
                      final task = state.items[index];
                      return TaskCard(
                        task: task,
                        onTap: () async {
                          await context.push(RoutePaths.taskDetails(task.id));
                          if (context.mounted) {
                            context
                                .read<TasksBloc>()
                                .add(const TasksRequested(refresh: true));
                          }
                        },
                        onStatusSelected: (newStatus) {
                          context.read<TasksBloc>().add(
                                TaskQuickStatusUpdated(
                                  taskId: task.id,
                                  status: newStatus,
                                ),
                              );
                        },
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

class _QuickTabChip extends StatelessWidget {
  const _QuickTabChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onSelected(),
    );
  }
}
