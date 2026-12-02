import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/features/activity/data/models/activity_log_model.dart';
import 'package:taskflow_mobile/features/activity/data/repositories/activity_repository.dart';
import 'package:taskflow_mobile/features/projects/data/models/project_model.dart';
import 'package:taskflow_mobile/features/projects/data/repositories/projects_repository.dart';
import 'package:taskflow_mobile/features/tasks/data/models/task_model.dart';
import 'package:taskflow_mobile/features/tasks/data/repositories/tasks_repository.dart';

sealed class ProjectDetailsEvent extends Equatable {
  const ProjectDetailsEvent();

  @override
  List<Object?> get props => [];
}

class ProjectDetailsRequested extends ProjectDetailsEvent {
  const ProjectDetailsRequested(this.projectId);

  final String projectId;

  @override
  List<Object?> get props => [projectId];
}

class ProjectArchiveRequested extends ProjectDetailsEvent {
  const ProjectArchiveRequested(this.projectId);

  final String projectId;

  @override
  List<Object?> get props => [projectId];
}

class ProjectDeleteRequested extends ProjectDetailsEvent {
  const ProjectDeleteRequested(this.projectId);

  final String projectId;

  @override
  List<Object?> get props => [projectId];
}

enum ProjectDetailsStatus {
  initial,
  loading,
  loaded,
  archiving,
  archived,
  deleted,
  failure,
}

class ProjectDetailsState extends Equatable {
  const ProjectDetailsState({
    this.status = ProjectDetailsStatus.initial,
    this.project,
    this.tasks = const [],
    this.activities = const [],
    this.errorMessage,
    this.isNotFound = false,
  });

  final ProjectDetailsStatus status;
  final ProjectModel? project;
  final List<TaskModel> tasks;
  final List<ActivityLogModel> activities;
  final String? errorMessage;
  final bool isNotFound;

  ProjectDetailsState copyWith({
    ProjectDetailsStatus? status,
    ProjectModel? project,
    List<TaskModel>? tasks,
    List<ActivityLogModel>? activities,
    String? errorMessage,
    bool clearError = false,
    bool? isNotFound,
  }) {
    return ProjectDetailsState(
      status: status ?? this.status,
      project: project ?? this.project,
      tasks: tasks ?? this.tasks,
      activities: activities ?? this.activities,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isNotFound: isNotFound ?? this.isNotFound,
    );
  }

  @override
  List<Object?> get props =>
      [status, project, tasks, activities, errorMessage, isNotFound];
}

class ProjectDetailsBloc
    extends Bloc<ProjectDetailsEvent, ProjectDetailsState> {
  ProjectDetailsBloc({
    required ProjectsRepository projectsRepository,
    required TasksRepository tasksRepository,
    required ActivityRepository activityRepository,
  })  : _projectsRepository = projectsRepository,
        _tasksRepository = tasksRepository,
        _activityRepository = activityRepository,
        super(const ProjectDetailsState()) {
    on<ProjectDetailsRequested>(_onRequested);
    on<ProjectArchiveRequested>(_onArchiveRequested);
    on<ProjectDeleteRequested>(_onDeleteRequested);
  }

  final ProjectsRepository _projectsRepository;
  final TasksRepository _tasksRepository;
  final ActivityRepository _activityRepository;

  Future<void> _onRequested(
    ProjectDetailsRequested event,
    Emitter<ProjectDetailsState> emit,
  ) async {
    emit(state.copyWith(
      status: ProjectDetailsStatus.loading,
      clearError: true,
      isNotFound: false,
    ));
    try {
      final projectFuture = _projectsRepository.getProjectById(event.projectId);
      final tasksFuture = _tasksRepository.getTasks(
        projectId: event.projectId,
        limit: 50,
      );
      final activityFuture = _activityRepository
          .getActivity(projectId: event.projectId, limit: 20)
          .catchError(
            (_) => PaginatedResponse<ActivityLogModel>(
              items: const [],
              meta: PaginationMeta.empty(),
            ),
          );

      final results = await Future.wait([
        projectFuture,
        tasksFuture,
        activityFuture,
      ]);

      final project = results[0] as ProjectModel;
      final taskPage = results[1] as PaginatedResponse<TaskModel>;
      final activityPage = results[2] as PaginatedResponse<ActivityLogModel>;

      emit(state.copyWith(
        status: ProjectDetailsStatus.loaded,
        project: project,
        tasks: taskPage.items,
        activities: activityPage.items,
        isNotFound: false,
      ));
    } on NotFoundFailure catch (f) {
      emit(state.copyWith(
        status: ProjectDetailsStatus.failure,
        errorMessage: f.message,
        isNotFound: true,
      ));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: ProjectDetailsStatus.failure,
        errorMessage: f.message,
        isNotFound: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: ProjectDetailsStatus.failure,
        errorMessage: Failure.fromException(e).message,
        isNotFound: false,
      ));
    }
  }

  Future<void> _onArchiveRequested(
    ProjectArchiveRequested event,
    Emitter<ProjectDetailsState> emit,
  ) async {
    emit(state.copyWith(
      status: ProjectDetailsStatus.archiving,
      clearError: true,
    ));
    try {
      final archived = await _projectsRepository.archiveProject(event.projectId);
      emit(state.copyWith(
        status: ProjectDetailsStatus.archived,
        project: archived,
      ));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: ProjectDetailsStatus.loaded,
        errorMessage: f.message,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: ProjectDetailsStatus.loaded,
        errorMessage: Failure.fromException(e).message,
      ));
    }
  }

  Future<void> _onDeleteRequested(
    ProjectDeleteRequested event,
    Emitter<ProjectDetailsState> emit,
  ) async {
    emit(state.copyWith(
      status: ProjectDetailsStatus.archiving,
      clearError: true,
    ));
    try {
      await _projectsRepository.deleteProject(event.projectId);
      emit(state.copyWith(status: ProjectDetailsStatus.deleted));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: ProjectDetailsStatus.loaded,
        errorMessage: f.message,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: ProjectDetailsStatus.loaded,
        errorMessage: Failure.fromException(e).message,
      ));
    }
  }
}
