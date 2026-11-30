import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow_mobile/app/dependency_injection.dart';
import 'package:taskflow_mobile/app/route_paths.dart';
import 'package:taskflow_mobile/features/activity/presentation/bloc/activity_bloc.dart';
import 'package:taskflow_mobile/features/activity/presentation/pages/activity_page.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:taskflow_mobile/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:taskflow_mobile/features/auth/presentation/pages/login_page.dart';
import 'package:taskflow_mobile/features/auth/presentation/pages/register_page.dart';
import 'package:taskflow_mobile/features/auth/presentation/pages/splash_page.dart';
import 'package:taskflow_mobile/features/comments/presentation/bloc/comments_bloc.dart';
import 'package:taskflow_mobile/features/dashboard/presentation/pages/analytics_page.dart';
import 'package:taskflow_mobile/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:taskflow_mobile/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:taskflow_mobile/features/notifications/presentation/pages/notifications_page.dart';
import 'package:taskflow_mobile/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:taskflow_mobile/features/profile/presentation/pages/profile_page.dart';
import 'package:taskflow_mobile/features/projects/presentation/bloc/project_details_bloc.dart';
import 'package:taskflow_mobile/features/projects/presentation/bloc/project_members_bloc.dart';
import 'package:taskflow_mobile/features/projects/presentation/pages/project_details_page.dart';
import 'package:taskflow_mobile/features/projects/presentation/pages/project_form_page.dart';
import 'package:taskflow_mobile/features/projects/presentation/pages/project_members_page.dart';
import 'package:taskflow_mobile/features/projects/presentation/pages/projects_page.dart';
import 'package:taskflow_mobile/features/settings/presentation/pages/settings_page.dart';
import 'package:taskflow_mobile/features/tasks/presentation/bloc/kanban_bloc.dart';
import 'package:taskflow_mobile/features/tasks/presentation/bloc/task_details_bloc.dart';
import 'package:taskflow_mobile/features/tasks/presentation/bloc/task_form_bloc.dart';
import 'package:taskflow_mobile/features/tasks/presentation/pages/kanban_board_page.dart';
import 'package:taskflow_mobile/features/tasks/presentation/pages/task_details_page.dart';
import 'package:taskflow_mobile/features/tasks/presentation/pages/task_form_page.dart';
import 'package:taskflow_mobile/features/tasks/presentation/pages/tasks_page.dart';

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

class AppRouter {
  AppRouter._();

  static String? evaluateRedirect(AuthState authState, String matchedLocation) {
    const publicLocations = {
      RoutePaths.login,
      RoutePaths.register,
      RoutePaths.forgotPassword,
    };

    if (authState is AuthInitial || authState is AuthChecking) {
      return matchedLocation == RoutePaths.splash ? null : RoutePaths.splash;
    }

    if (authState is AuthAuthenticated) {
      if (matchedLocation == RoutePaths.splash ||
          publicLocations.contains(matchedLocation)) {
        return RoutePaths.dashboard;
      }
      return null;
    }

    if (publicLocations.contains(matchedLocation)) {
      return null;
    }
    return RoutePaths.login;
  }

  static GoRouter create(AuthBloc authBloc) {
    return GoRouter(
      initialLocation: RoutePaths.splash,
      refreshListenable: GoRouterRefreshStream(authBloc.stream),
      redirect: (context, state) =>
          evaluateRedirect(authBloc.state, state.matchedLocation),
      routes: [
        GoRoute(
          path: RoutePaths.splash,
          builder: (_, _) => const SplashPage(),
        ),
        GoRoute(
          path: RoutePaths.login,
          builder: (_, _) => const LoginPage(),
        ),
        GoRoute(
          path: RoutePaths.register,
          builder: (_, _) => const RegisterPage(),
        ),
        GoRoute(
          path: RoutePaths.forgotPassword,
          builder: (_, _) => const ForgotPasswordPage(),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return _MainShellScaffold(navigationShell: navigationShell);
          },
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: RoutePaths.dashboard,
                  builder: (_, _) => const DashboardPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: RoutePaths.projects,
                  builder: (_, _) => const ProjectsPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: RoutePaths.tasks,
                  builder: (_, _) => const TasksPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: RoutePaths.notifications,
                  builder: (_, _) => const NotificationsPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: RoutePaths.profile,
                  builder: (_, _) => BlocProvider(
                    create: (_) => sl<ProfileBloc>(),
                    child: const ProfilePage(),
                  ),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: RoutePaths.analytics,
          builder: (_, _) => const AnalyticsPage(),
        ),
        GoRoute(
          path: RoutePaths.createProject,
          builder: (_, _) => const ProjectFormPage(),
        ),
        GoRoute(
          path: '/projects/:projectId',
          builder: (_, state) {
            final projectId = state.pathParameters['projectId']!;
            return BlocProvider(
              create: (_) => sl<ProjectDetailsBloc>(),
              child: ProjectDetailsPage(projectId: projectId),
            );
          },
        ),
        GoRoute(
          path: '/projects/:projectId/edit',
          builder: (_, state) => ProjectFormPage(
            projectId: state.pathParameters['projectId'],
          ),
        ),
        GoRoute(
          path: '/projects/:projectId/members',
          builder: (_, state) {
            final projectId = state.pathParameters['projectId']!;
            return BlocProvider(
              create: (_) => sl<ProjectMembersBloc>(),
              child: ProjectMembersPage(projectId: projectId),
            );
          },
        ),
        GoRoute(
          path: RoutePaths.createTask,
          builder: (_, state) => BlocProvider(
            create: (_) => sl<TaskFormBloc>(),
            child: TaskFormPage(
              initialProjectId: state.uri.queryParameters['projectId'],
            ),
          ),
        ),
        GoRoute(
          path: '/tasks/board',
          builder: (_, state) => BlocProvider(
            create: (_) => sl<KanbanBloc>(),
            child: KanbanBoardPage(
              projectId: state.uri.queryParameters['projectId'],
            ),
          ),
        ),
        GoRoute(
          path: '/tasks/:taskId',
          builder: (_, state) {
            final taskId = state.pathParameters['taskId']!;
            return MultiBlocProvider(
              providers: [
                BlocProvider(create: (_) => sl<TaskDetailsBloc>()),
                BlocProvider(create: (_) => sl<CommentsBloc>()),
              ],
              child: TaskDetailsPage(taskId: taskId),
            );
          },
        ),
        GoRoute(
          path: '/tasks/:taskId/edit',
          builder: (_, state) => BlocProvider(
            create: (_) => sl<TaskFormBloc>(),
            child: TaskFormPage(
              taskId: state.pathParameters['taskId'],
            ),
          ),
        ),
        GoRoute(
          path: RoutePaths.activity,
          builder: (_, state) => BlocProvider(
            create: (_) => sl<ActivityBloc>(),
            child: ActivityPage(
              projectId: state.uri.queryParameters['projectId'],
              taskId: state.uri.queryParameters['taskId'],
            ),
          ),
        ),
        GoRoute(
          path: RoutePaths.settings,
          builder: (_, _) => const SettingsPage(),
        ),
      ],
    );
  }
}

class _MainShellScaffold extends StatelessWidget {
  const _MainShellScaffold({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: BlocBuilder<NotificationsBloc, NotificationsState>(
        buildWhen: (prev, curr) => prev.unreadCount != curr.unreadCount,
        builder: (context, notifState) {
          return NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: (index) {
              navigationShell.goBranch(
                index,
                initialLocation: index == navigationShell.currentIndex,
              );
            },
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard),
                label: 'Dashboard',
              ),
              const NavigationDestination(
                icon: Icon(Icons.folder_outlined),
                selectedIcon: Icon(Icons.folder),
                label: 'Projects',
              ),
              const NavigationDestination(
                icon: Icon(Icons.check_box_outlined),
                selectedIcon: Icon(Icons.check_box),
                label: 'My Tasks',
              ),
              NavigationDestination(
                icon: Badge.count(
                  isLabelVisible: notifState.unreadCount > 0,
                  count: notifState.unreadCount,
                  child: const Icon(Icons.notifications_outlined),
                ),
                selectedIcon: Badge.count(
                  isLabelVisible: notifState.unreadCount > 0,
                  count: notifState.unreadCount,
                  child: const Icon(Icons.notifications),
                ),
                label: 'Alerts',
              ),
              const NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          );
        },
      ),
    );
  }
}
