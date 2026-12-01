import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow_mobile/app/route_paths.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';
import 'package:taskflow_mobile/core/utils/date_formatter.dart';
import 'package:taskflow_mobile/core/widgets/state_views.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:taskflow_mobile/features/notifications/data/models/notification_model.dart';
import 'package:taskflow_mobile/features/notifications/presentation/bloc/notifications_bloc.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final _scrollController = ScrollController();
  bool _unreadOnly = false;

  @override
  void initState() {
    super.initState();
    final recipientId = context.read<AuthBloc>().currentUser?.id ?? '';
    context
        .read<NotificationsBloc>()
        .add(NotificationsRequested(recipientId: recipientId));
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

  (IconData, Color) _styleFor(NotificationType type) {
    return switch (type) {
      NotificationType.taskAssigned =>
        (Icons.assignment_ind_outlined, AppColors.secondary),
      NotificationType.taskUpdated => (Icons.update, AppColors.primary),
      NotificationType.taskCompleted =>
        (Icons.check_circle_outline, AppColors.completed),
      NotificationType.commentAdded =>
        (Icons.chat_bubble_outline, AppColors.priorityMedium),
      NotificationType.projectMemberAdded =>
        (Icons.group_add_outlined, AppColors.primary),
      NotificationType.projectMemberRemoved =>
        (Icons.person_remove_outlined, AppColors.error),
      NotificationType.unknown =>
        (Icons.notifications_outlined, AppColors.todo),
    };
  }

  @override
  Widget build(BuildContext context) {
    final recipientId = context.watch<AuthBloc>().currentUser?.id ?? '';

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
                onPressed: recipientId.isEmpty
                    ? null
                    : () => context.read<NotificationsBloc>().add(
                          AllNotificationsMarkedRead(recipientId: recipientId),
                        ),
                child: const Text('Mark all read'),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          BlocBuilder<NotificationsBloc, NotificationsState>(
            buildWhen: (prev, curr) => prev.unreadCount != curr.unreadCount,
            builder: (context, state) {
              return Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: [
                    FilterChip(
                      label: Text('Unread (${state.unreadCount})'),
                      selected: _unreadOnly,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _unreadOnly = true),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: const Text('All'),
                      selected: !_unreadOnly,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _unreadOnly = false),
                    ),
                  ],
                ),
              );
            },
          ),
          Expanded(
            child: BlocConsumer<NotificationsBloc, NotificationsState>(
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
                    message:
                        state.errorMessage ?? 'Unable to load notifications.',
                    onRetry: () => context.read<NotificationsBloc>().add(
                          NotificationsRequested(recipientId: recipientId),
                        ),
                  );
                }

                final visibleItems = _unreadOnly
                    ? state.items.where((n) => !n.isRead).toList()
                    : state.items;

                if (state.status == NotificationsLoadStatus.empty ||
                    visibleItems.isEmpty) {
                  return EmptyStateView(
                    title: _unreadOnly ? 'No unread alerts' : 'All caught up',
                    message: _unreadOnly
                        ? 'You have read all your notifications.'
                        : 'You have no notifications yet.',
                    icon: Icons.notifications_none,
                  );
                }

                final grouped = <String, List<NotificationModel>>{};
                for (final item in visibleItems) {
                  final group =
                      DateFormatter.formatRelativeDayGroup(item.createdAt);
                  grouped.putIfAbsent(group, () => []).add(item);
                }
                final entries = grouped.entries.toList();

                return RefreshIndicator(
                  onRefresh: () async {
                    context.read<NotificationsBloc>().add(
                          NotificationsRequested(
                            recipientId: recipientId,
                            refresh: true,
                          ),
                        );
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
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              groupTitle,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          ...notifications.map((n) {
                            final (icon, iconColor) = _styleFor(n.type);
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Card(
                                color: n.isRead ? null : AppColors.primaryLight,
                                clipBehavior: Clip.antiAlias,
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 6,
                                  ),
                                  leading: CircleAvatar(
                                    backgroundColor:
                                        iconColor.withValues(alpha: 0.14),
                                    child: Icon(icon, color: iconColor),
                                  ),
                                  title: Text(
                                    n.type.label,
                                    style: TextStyle(
                                      fontWeight: n.isRead
                                          ? FontWeight.w500
                                          : FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 2),
                                      Text(n.message),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${n.sender?.name ?? 'System'} • ${DateFormatter.formatTimeAgo(n.createdAt)}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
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
                                      context.read<NotificationsBloc>().add(
                                            NotificationMarkedRead(
                                              notificationId: n.id,
                                              recipientId: recipientId,
                                            ),
                                          );
                                    }
                                    if (n.taskId != null) {
                                      context.push(
                                        RoutePaths.taskDetails(n.taskId!),
                                      );
                                    } else if (n.projectId != null) {
                                      context.push(
                                        RoutePaths.projectDetails(n.projectId!),
                                      );
                                    }
                                  },
                                ),
                              ),
                            );
                          }),
                          const SizedBox(height: 6),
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
