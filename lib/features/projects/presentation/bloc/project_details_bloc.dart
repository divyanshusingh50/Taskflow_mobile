import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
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

enum ProjectDetailsStatus { initial, loading, loaded, archiving, archived, failure }

class ProjectDetailsState extends Equatable {
  const ProjectDetailsState({
    this.status = ProjectDetailsStatus.initial,
    this.project,
    this.tasks = const [],
    this.errorMessage,
  });

  final ProjectDetailsStatus status;
  final ProjectModel? project;
  final List<TaskModel> tasks;
  final String? errorMessage;

  ProjectDetailsState copyWith({
    ProjectDetailsStatus? status,
    ProjectModel? project,
    List<TaskModel>? tasks,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ProjectDetailsState(
      status: status ?? this.status,
      project: project ?? this.project,
      tasks: tasks ?? this.tasks,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, project, tasks, errorMessage];
}

class ProjectDetailsBloc
    extends Bloc<ProjectDetailsEvent, ProjectDetailsState> {
  ProjectDetailsBloc({
    required ProjectsRepository projectsRepository,
    required TasksRepository tasksRepository,
  })  : _projectsRepository = projectsRepository,
        _tasksRepository = tasksRepository,
        super(const ProjectDetailsState()) {
    on<ProjectDetailsRequested>(_onRequested);
    on<ProjectArchiveRequested>(_onArchiveRequested);
  }

  final ProjectsRepository _projectsRepository;
  final TasksRepository _tasksRepository;

  Future<void> _onRequested(
    ProjectDetailsRequested event,
    Emitter<ProjectDetailsState> emit,
  ) async {
    emit(state.copyWith(
      status: ProjectDetailsStatus.loading,
      clearError: true,
    ));
    try {
      final results = await Future.wait([
        _projectsRepository.getProjectById(event.projectId),
        _tasksRepository.getTasks(projectId: event.projectId, limit: 50),
      ]);
      final project = results[0] as ProjectModel;
      final taskPage = results[1] as dynamic;
      emit(state.copyWith(
        status: ProjectDetailsStatus.loaded,
        project: project,
        tasks: (taskPage.items as List<TaskModel>),
      ));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: ProjectDetailsStatus.failure,
        errorMessage: f.message,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: ProjectDetailsStatus.failure,
        errorMessage: Failure.fromException(e).message,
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
}
