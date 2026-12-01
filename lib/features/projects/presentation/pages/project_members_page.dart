import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';
import 'package:taskflow_mobile/core/widgets/app_text_field.dart';
import 'package:taskflow_mobile/core/widgets/state_views.dart';
import 'package:taskflow_mobile/core/widgets/user_avatar.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:taskflow_mobile/features/projects/presentation/bloc/project_members_bloc.dart';
import 'package:taskflow_mobile/features/projects/presentation/widgets/member_tile.dart';

class ProjectMembersPage extends StatefulWidget {
  const ProjectMembersPage({super.key, required this.projectId});

  final String projectId;

  @override
  State<ProjectMembersPage> createState() => _ProjectMembersPageState();
}

class _ProjectMembersPageState extends State<ProjectMembersPage> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    context
        .read<ProjectMembersBloc>()
        .add(ProjectMembersRequested(widget.projectId));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        context.read<ProjectMembersBloc>().add(
              UserSearchRequested(projectId: widget.projectId, query: query),
            );
      }
    });
  }

  Future<void> _confirmRemove(UserSummaryModel user, String actorId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove member'),
        content: Text('Remove ${user.name} from this project?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      context.read<ProjectMembersBloc>().add(
            MemberRemoved(
              projectId: widget.projectId,
              userId: user.id,
              actorUserId: actorId,
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = context.watch<AuthBloc>().currentUser;
    final currentUserId = currentUser?.id ?? '';
    final isAdmin = currentUser?.isAdmin ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Project Members')),
      body: BlocConsumer<ProjectMembersBloc, ProjectMembersState>(
        listener: (context, state) {
          if (state.actionMessage != null) {
            _searchController.clear();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.actionMessage!)),
            );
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
          if (state.status == ProjectMembersStatus.loading &&
              state.project == null) {
            return const AppLoader(message: 'Loading members...');
          }
          if (state.status == ProjectMembersStatus.failure &&
              state.project == null) {
            return ErrorStateView(
              message: state.errorMessage ?? 'Unable to load members.',
              onRetry: () => context
                  .read<ProjectMembersBloc>()
                  .add(ProjectMembersRequested(widget.projectId)),
            );
          }
          final project = state.project;
          if (project == null) {
            return const EmptyStateView(
              title: 'Project not found',
              message: 'Unable to display members for this project.',
            );
          }

          final canManage = isAdmin;

          return RefreshIndicator(
            onRefresh: () async {
              context
                  .read<ProjectMembersBloc>()
                  .add(ProjectMembersRequested(widget.projectId));
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (canManage) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Add Member',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 12),
                          SearchField(
                            controller: _searchController,
                            hint: 'Search users by name or email...',
                            onChanged: _onSearchChanged,
                          ),
                          if (state.isSearching) ...[
                            const SizedBox(height: 12),
                            const LinearProgressIndicator(),
                          ],
                          if (state.searchResults.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            const Divider(),
                            ...state.searchResults.take(8).map(
                                  (user) => ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: UserAvatar(
                                      name: user.name,
                                      imageUrl: user.profileImage,
                                      radius: 18,
                                    ),
                                    title: Text(user.name),
                                    subtitle: Text(user.email),
                                    trailing: FilledButton.tonal(
                                      onPressed: state.status ==
                                              ProjectMembersStatus.submitting
                                          ? null
                                          : () => context
                                              .read<ProjectMembersBloc>()
                                              .add(
                                                MemberAdded(
                                                  projectId: widget.projectId,
                                                  userId: user.id,
                                                  actorUserId: currentUserId,
                                                ),
                                              ),
                                      child: const Text('Add'),
                                    ),
                                  ),
                                ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                SectionHeader(
                  title: 'Members (${project.members.length})',
                ),
                const SizedBox(height: 8),
                if (project.members.isEmpty)
                  const EmptyStateView(
                    title: 'No members yet',
                    message: 'Add team members above to collaborate.',
                  )
                else
                  Card(
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: project.members.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final member = project.members[index];
                        final isOwner = project.isOwner(member.user.id);
                        return MemberTile(
                          member: member,
                          isOwner: isOwner,
                          canManage: canManage,
                          onRemove: () =>
                              _confirmRemove(member.user, currentUserId),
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
