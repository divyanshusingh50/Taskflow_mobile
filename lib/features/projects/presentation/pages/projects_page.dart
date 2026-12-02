import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow_mobile/app/route_paths.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/widgets/app_text_field.dart';
import 'package:taskflow_mobile/core/widgets/state_views.dart';
import 'package:taskflow_mobile/core/widgets/user_avatar.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:taskflow_mobile/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:taskflow_mobile/features/projects/presentation/bloc/projects_bloc.dart';
import 'package:taskflow_mobile/features/projects/presentation/widgets/project_card.dart';

class ProjectsPage extends StatefulWidget {
  const ProjectsPage({super.key});

  @override
  State<ProjectsPage> createState() => _ProjectsPageState();
}

class _ProjectsPageState extends State<ProjectsPage> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    final bloc = context.read<ProjectsBloc>();
    if (bloc.state.status == ProjectsLoadStatus.initial) {
      bloc.add(const ProjectsRequested());
    }
    if (context.read<AuthBloc>().currentUser != null) {
      context
          .read<NotificationsBloc>()
          .add(const NotificationUnreadCountRequested());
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
      context.read<ProjectsBloc>().add(const ProjectsNextPageRequested());
    }
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) {
        context.read<ProjectsBloc>().add(ProjectsSearchChanged(query));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().currentUser;
    final isAdmin = user?.isAdmin ?? false;
    final orgName = user?.displayOrganisationName ?? '';
    final orgLogo = user?.organisation?.logo;

    return Scaffold(
      appBar: AppBar(
        title: orgName.isEmpty
            ? const Text('Projects')
            : Row(
                children: [
                  if (orgLogo != null && orgLogo.isNotEmpty) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        orgLogo,
                        width: 28,
                        height: 28,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.business_outlined,
                          size: 22,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Projects'),
                        Text(
                          orgName,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
        actions: [
          if (user != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: GestureDetector(
                onTap: () => context.go(RoutePaths.profile),
                child: UserAvatar(
                  name: user.name,
                  imageUrl: user.profileImage,
                  radius: 17,
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: isAdmin
          ? SizedBox(
              width: 52,
              height: 52,
              child: FloatingActionButton(
                heroTag: 'projects_fab',
                tooltip: 'New Project',
                onPressed: () => context.push(RoutePaths.createProject),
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
              hint: 'Search projects...',
              onChanged: _onSearchChanged,
            ),
          ),
          BlocBuilder<ProjectsBloc, ProjectsState>(
            buildWhen: (prev, curr) => prev.statusFilter != curr.statusFilter,
            builder: (context, state) {
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    FilterChip(
                      label: const Text('All'),
                      selected: state.statusFilter == null,
                      showCheckmark: false,
                      onSelected: (_) => context.read<ProjectsBloc>().add(
                            const ProjectsStatusFilterChanged(null),
                          ),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: const Text('Active'),
                      selected: state.statusFilter == ProjectStatus.active,
                      showCheckmark: false,
                      onSelected: (_) => context.read<ProjectsBloc>().add(
                            const ProjectsStatusFilterChanged(
                              ProjectStatus.active,
                            ),
                          ),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: const Text('Archived'),
                      selected: state.statusFilter == ProjectStatus.archived,
                      showCheckmark: false,
                      onSelected: (_) => context.read<ProjectsBloc>().add(
                            const ProjectsStatusFilterChanged(
                              ProjectStatus.archived,
                            ),
                          ),
                    ),
                  ],
                ),
              );
            },
          ),
          Expanded(
            child: BlocConsumer<ProjectsBloc, ProjectsState>(
              listener: (context, state) {
                if (state.errorMessage != null && state.items.isNotEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(state.errorMessage!)),
                  );
                }
              },
              builder: (context, state) {
                if (state.status == ProjectsLoadStatus.loading &&
                    state.items.isEmpty) {
                  return const AppLoader(message: 'Loading projects...');
                }
                if (state.status == ProjectsLoadStatus.failure &&
                    state.items.isEmpty) {
                  return ErrorStateView(
                    message: state.errorMessage ?? 'Unable to load projects.',
                    onRetry: () => context
                        .read<ProjectsBloc>()
                        .add(const ProjectsRequested()),
                  );
                }
                if (state.status == ProjectsLoadStatus.empty ||
                    state.items.isEmpty) {
                  return EmptyStateView(
                    title: 'No projects found',
                    message: isAdmin
                        ? 'Create a project or get added as a member to see projects here.'
                        : 'You have not created or been added to any projects yet.',
                    icon: Icons.folder_open_outlined,
                    actionLabel: isAdmin ? 'Create Project' : null,
                    onAction: isAdmin
                        ? () => context.push(RoutePaths.createProject)
                        : null,
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    context
                        .read<ProjectsBloc>()
                        .add(const ProjectsRequested(refresh: true));
                  },
                  child: ListView.separated(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount:
                        state.items.length + (state.isLoadingMore ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      if (index >= state.items.length) {
                        return const PaginationLoader();
                      }
                      final project = state.items[index];
                      return ProjectCard(
                        project: project,
                        onTap: () => context
                            .push(RoutePaths.projectDetails(project.id)),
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
