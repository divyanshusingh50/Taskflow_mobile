import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow_mobile/app/dependency_injection.dart';
import 'package:taskflow_mobile/app/router.dart';
import 'package:taskflow_mobile/core/constants/app_constants.dart';
import 'package:taskflow_mobile/core/theme/app_theme.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:taskflow_mobile/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:taskflow_mobile/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:taskflow_mobile/features/profile/data/repositories/profile_repository.dart';
import 'package:taskflow_mobile/features/projects/presentation/bloc/projects_bloc.dart';
import 'package:taskflow_mobile/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:taskflow_mobile/features/tasks/presentation/bloc/tasks_bloc.dart';

class TaskFlowApp extends StatefulWidget {
  const TaskFlowApp({super.key});

  @override
  State<TaskFlowApp> createState() => _TaskFlowAppState();
}

class _TaskFlowAppState extends State<TaskFlowApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = AppRouter.create(sl<AuthBloc>());
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: sl<AuthBloc>()),
        BlocProvider<SettingsBloc>.value(value: sl<SettingsBloc>()),
        BlocProvider<DashboardBloc>.value(value: sl<DashboardBloc>()),
        BlocProvider<ProjectsBloc>.value(value: sl<ProjectsBloc>()),
        BlocProvider<TasksBloc>.value(value: sl<TasksBloc>()),
        BlocProvider<NotificationsBloc>.value(value: sl<NotificationsBloc>()),
      ],
      child: BlocListener<AuthBloc, AuthState>(
        listenWhen: (prev, curr) =>
            (curr is AuthAuthenticated && prev is! AuthAuthenticated) ||
            (curr is AuthUnauthenticated && prev is! AuthUnauthenticated),
        listener: (context, authState) {
          if (authState is AuthAuthenticated) {
            sl<ProfileRepository>().clearCache();
            context
                .read<ProjectsBloc>()
                .add(const ProjectsRequested(refresh: true));
            context.read<TasksBloc>().add(const TasksRequested(refresh: true));
            context
                .read<NotificationsBloc>()
                .add(const NotificationsRequested(refresh: true));
            context
                .read<DashboardBloc>()
                .add(const DashboardRequested(refresh: true));
          } else if (authState is AuthUnauthenticated) {
            sl<ProfileRepository>().clearCache();
            context.read<ProjectsBloc>().add(const ProjectsReset());
            context.read<TasksBloc>().add(const TasksReset());
            context.read<NotificationsBloc>().add(const NotificationsReset());
            context.read<DashboardBloc>().add(const DashboardReset());
          }
        },
        child: BlocBuilder<SettingsBloc, SettingsState>(
          buildWhen: (prev, curr) => prev.themeMode != curr.themeMode,
          builder: (context, settingsState) {
            return MaterialApp.router(
              title: AppConstants.appName,
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: settingsState.themeMode,
              routerConfig: _router,
            );
          },
        ),
      ),
    );
  }
}
