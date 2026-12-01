import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskflow_mobile/core/network/auth_interceptor.dart';
import 'package:taskflow_mobile/core/network/dio_client.dart';
import 'package:taskflow_mobile/core/network/health_repository.dart';
import 'package:taskflow_mobile/core/storage/preferences_storage.dart';
import 'package:taskflow_mobile/core/storage/token_storage.dart';
import 'package:taskflow_mobile/features/activity/data/repositories/activity_repository.dart';
import 'package:taskflow_mobile/features/activity/presentation/bloc/activity_bloc.dart';
import 'package:taskflow_mobile/features/auth/data/repositories/auth_repository.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:taskflow_mobile/features/comments/data/repositories/comments_repository.dart';
import 'package:taskflow_mobile/features/comments/presentation/bloc/comments_bloc.dart';
import 'package:taskflow_mobile/features/dashboard/data/repositories/dashboard_repository.dart';
import 'package:taskflow_mobile/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:taskflow_mobile/features/notifications/data/repositories/notifications_repository.dart';
import 'package:taskflow_mobile/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:taskflow_mobile/features/organisations/data/repositories/organisation_repository.dart';
import 'package:taskflow_mobile/features/profile/data/repositories/profile_repository.dart';
import 'package:taskflow_mobile/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:taskflow_mobile/features/projects/data/repositories/projects_repository.dart';
import 'package:taskflow_mobile/features/projects/presentation/bloc/project_details_bloc.dart';
import 'package:taskflow_mobile/features/projects/presentation/bloc/project_members_bloc.dart';
import 'package:taskflow_mobile/features/projects/presentation/bloc/projects_bloc.dart';
import 'package:taskflow_mobile/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:taskflow_mobile/features/tasks/data/repositories/tasks_repository.dart';
import 'package:taskflow_mobile/features/tasks/presentation/bloc/kanban_bloc.dart';
import 'package:taskflow_mobile/features/tasks/presentation/bloc/task_details_bloc.dart';
import 'package:taskflow_mobile/features/tasks/presentation/bloc/task_form_bloc.dart';
import 'package:taskflow_mobile/features/tasks/presentation/bloc/tasks_bloc.dart';

final GetIt sl = GetIt.instance;

Future<void> initDependencies({SharedPreferences? sharedPreferences}) async {
  await sl.reset();

  final prefs = sharedPreferences ?? await SharedPreferences.getInstance();

  // Storage
  sl.registerLazySingleton<TokenStorage>(() => SecureTokenStorage());
  sl.registerLazySingleton<PreferencesStorage>(() => PreferencesStorage(prefs));

  // Network
  sl.registerLazySingleton<AuthInterceptor>(
    () => AuthInterceptor(tokenStorage: sl<TokenStorage>()),
  );
  sl.registerLazySingleton<DioClient>(
    () => DioClient(authInterceptor: sl<AuthInterceptor>()),
  );

  // Repositories
  sl.registerLazySingleton<HealthRepository>(
    () => HealthRepositoryImpl(dioClient: sl<DioClient>()),
  );
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      dioClient: sl<DioClient>(),
      tokenStorage: sl<TokenStorage>(),
    ),
  );
  sl.registerLazySingleton<OrganisationRepository>(
    () => OrganisationRepositoryImpl(
      dioClient: sl<DioClient>(),
      tokenStorage: sl<TokenStorage>(),
    ),
  );
  sl.registerLazySingleton<ProfileRepository>(
    () => ProfileRepositoryImpl(dioClient: sl<DioClient>()),
  );
  sl.registerLazySingleton<ProjectsRepository>(
    () => ProjectsRepositoryImpl(
      dioClient: sl<DioClient>(),
      profileRepository: sl<ProfileRepository>(),
    ),
  );
  sl.registerLazySingleton<TasksRepository>(
    () => TasksRepositoryImpl(
      dioClient: sl<DioClient>(),
      projectsRepository: sl<ProjectsRepository>(),
      profileRepository: sl<ProfileRepository>(),
    ),
  );
  sl.registerLazySingleton<CommentsRepository>(
    () => CommentsRepositoryImpl(
      dioClient: sl<DioClient>(),
      profileRepository: sl<ProfileRepository>(),
    ),
  );
  sl.registerLazySingleton<NotificationsRepository>(
    () => NotificationsRepositoryImpl(dioClient: sl<DioClient>()),
  );
  sl.registerLazySingleton<ActivityRepository>(
    () => ActivityRepositoryImpl(dioClient: sl<DioClient>()),
  );
  sl.registerLazySingleton<DashboardRepository>(
    () => DashboardRepositoryImpl(
      dioClient: sl<DioClient>(),
      projectsRepository: sl<ProjectsRepository>(),
      tasksRepository: sl<TasksRepository>(),
      activityRepository: sl<ActivityRepository>(),
    ),
  );

  // Shared global BLoCs
  sl.registerLazySingleton<AuthBloc>(
    () => AuthBloc(
      authRepository: sl<AuthRepository>(),
      organisationRepository: sl<OrganisationRepository>(),
      profileRepository: sl<ProfileRepository>(),
    ),
  );
  sl.registerLazySingleton<SettingsBloc>(
    () => SettingsBloc(
      preferencesStorage: sl<PreferencesStorage>(),
      healthRepository: sl<HealthRepository>(),
    ),
  );
  sl.registerLazySingleton<DashboardBloc>(
    () => DashboardBloc(dashboardRepository: sl<DashboardRepository>()),
  );
  sl.registerLazySingleton<ProjectsBloc>(
    () => ProjectsBloc(
      projectsRepository: sl<ProjectsRepository>(),
      activityRepository: sl<ActivityRepository>(),
    ),
  );
  sl.registerLazySingleton<TasksBloc>(
    () => TasksBloc(tasksRepository: sl<TasksRepository>()),
  );
  sl.registerLazySingleton<NotificationsBloc>(
    () => NotificationsBloc(
      notificationsRepository: sl<NotificationsRepository>(),
    ),
  );

  // Wire 401 unauthorized handling back to shared AuthBloc
  sl<AuthInterceptor>().onUnauthorized = () {
    sl<AuthBloc>().add(const SessionExpired());
  };

  // Screen-scoped BLoCs
  sl.registerFactory<ProfileBloc>(
    () => ProfileBloc(profileRepository: sl<ProfileRepository>()),
  );
  sl.registerFactory<ProjectDetailsBloc>(
    () => ProjectDetailsBloc(
      projectsRepository: sl<ProjectsRepository>(),
      tasksRepository: sl<TasksRepository>(),
      activityRepository: sl<ActivityRepository>(),
    ),
  );
  sl.registerFactory<ProjectMembersBloc>(
    () => ProjectMembersBloc(
      projectsRepository: sl<ProjectsRepository>(),
      profileRepository: sl<ProfileRepository>(),
      activityRepository: sl<ActivityRepository>(),
    ),
  );
  sl.registerFactory<TaskFormBloc>(
    () => TaskFormBloc(
      tasksRepository: sl<TasksRepository>(),
      projectsRepository: sl<ProjectsRepository>(),
      profileRepository: sl<ProfileRepository>(),
      activityRepository: sl<ActivityRepository>(),
    ),
  );
  sl.registerFactory<TaskDetailsBloc>(
    () => TaskDetailsBloc(
      tasksRepository: sl<TasksRepository>(),
      projectsRepository: sl<ProjectsRepository>(),
      activityRepository: sl<ActivityRepository>(),
    ),
  );
  sl.registerFactory<KanbanBloc>(
    () => KanbanBloc(tasksRepository: sl<TasksRepository>()),
  );
  sl.registerFactory<CommentsBloc>(
    () => CommentsBloc(
      commentsRepository: sl<CommentsRepository>(),
      activityRepository: sl<ActivityRepository>(),
    ),
  );
  sl.registerFactory<ActivityBloc>(
    () => ActivityBloc(activityRepository: sl<ActivityRepository>()),
  );
}
