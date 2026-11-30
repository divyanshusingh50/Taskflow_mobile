import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow_mobile/app/route_paths.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';
import 'package:taskflow_mobile/core/utils/date_formatter.dart';
import 'package:taskflow_mobile/core/widgets/state_views.dart';
import 'package:taskflow_mobile/features/notifications/data/models/notification_model.dart';
import 'package:taskflow_mobile/features/notifications/presentation/bloc/notifications_bloc.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    context.read<NotificationsBloc>().add(const NotificationsRequested());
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
      context
          .read<NotificationsBloc>()
          .add(const NotificationsNextPageRequested());
    }
  }

  IconData _iconFor(NotificationType type) {
    return switch (type) {
      NotificationType.assigned => Icons.assignment_ind_outlined,
      NotificationType.updated => Icons.update,
      NotificationType.completed => Icons.check_circle_outline,
      NotificationType.comment => Icons.chat_bubble_outline,
      NotificationType.projectInvite => Icons.group_add_outlined,
      NotificationType.unknown => Icons.notifications_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          BlocBuilder<NotificationsBloc, NotificationsState>(
            builder: (context, state) {
              if (state.unreadCount == 0 &&
                  !state.items.any((n) => !n.isRead)) {
                return const SizedBox.shrink();
              }
              return TextButton(
                onPressed: () => context
                    .read<NotificationsBloc>()
                    .add(const AllNotificationsMarkedRead()),
                child: const Text('Mark all read'),
              );
            },
          ),
        ],
      ),
      body: BlocConsumer<NotificationsBloc, NotificationsState>(
        listener: (context, state) {
          if (state.errorMessage != null && state.items.isNotEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.errorMessage!)),
            );
          }
        },
        builder: (context, state) {
          if (state.status == NotificationsLoadStatus.loading &&
              state.items.isEmpty) {
            return const AppLoader(message: 'Loading notifications...');
          }
          if (state.status == NotificationsLoadStatus.failure &&
              state.items.isEmpty) {
            return ErrorStateView(
              message: state.errorMessage ?? 'Unable to load notifications.',
              onRetry: () => context
                  .read<NotificationsBloc>()
                  .add(const NotificationsRequested()),
            );
          }
          if (state.status == NotificationsLoadStatus.empty ||
              state.items.isEmpty) {
            return const EmptyStateView(
              title: 'All caught up',
              message: 'You have no notifications yet.',
              icon: Icons.notifications_none,
            );
          }

          final grouped = <String, List<NotificationModel>>{};
          for (final item in state.items) {
            final group = DateFormatter.formatRelativeDayGroup(item.createdAt);
            grouped.putIfAbsent(group, () => []).add(item);
          }
          final entries = grouped.entries.toList();

          return RefreshIndicator(
            onRefresh: () async {
              context
                  .read<NotificationsBloc>()
                  .add(const NotificationsRequested(refresh: true));
            },
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: entries.length + (state.isLoadingMore ? 1 : 0),
              itemBuilder: (context, sectionIndex) {
                if (sectionIndex >= entries.length) {
                  return const PaginationLoader();
                }
                final groupTitle = entries[sectionIndex].key;
                final notifications = entries[sectionIndex].value;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        groupTitle,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    Card(
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: notifications.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, idx) {
                          final n = notifications[idx];
                          return ListTile(
                            tileColor: n.isRead
                                ? null
                                : AppColors.primary.withValues(alpha: 0.06),
                            leading: CircleAvatar(
                              backgroundColor:
                                  AppColors.primary.withValues(alpha: 0.14),
                              child: Icon(
                                _iconFor(n.type),
                                color: AppColors.primary,
                              ),
                            ),
                            title: Text(
                              n.message,
                              style: TextStyle(
                                fontWeight:
                                    n.isRead ? FontWeight.w400 : FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              '${n.sender?.name ?? 'System'} • ${DateFormatter.formatTimeAgo(n.createdAt)}',
                            ),
                            trailing: n.isRead
                                ? null
                                : Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                            onTap: () {
                              if (!n.isRead) {
                                context
                                    .read<NotificationsBloc>()
                                    .add(NotificationMarkedRead(n.id));
                              }
                              if (n.taskId != null) {
                                context.push(RoutePaths.taskDetails(n.taskId!));
                              } else if (n.projectId != null) {
                                context.push(
                                  RoutePaths.projectDetails(n.projectId!),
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
    );
  }
}
