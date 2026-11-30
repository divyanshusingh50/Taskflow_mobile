import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/features/projects/data/models/project_model.dart';
import 'package:taskflow_mobile/features/projects/data/repositories/projects_repository.dart';
import 'package:taskflow_mobile/features/tasks/data/models/task_model.dart';
import 'package:taskflow_mobile/features/tasks/data/repositories/tasks_repository.dart';

sealed class TaskDetailsEvent extends Equatable {
  const TaskDetailsEvent();

  @override
  List<Object?> get props => [];
}

class TaskDetailsRequested extends TaskDetailsEvent {
  const TaskDetailsRequested(this.taskId);

  final String taskId;

  @override
  List<Object?> get props => [taskId];
}

class TaskStatusUpdated extends TaskDetailsEvent {
  const TaskStatusUpdated({required this.taskId, required this.status});

  final String taskId;
  final TaskStatus status;

  @override
  List<Object?> get props => [taskId, status];
}

class TaskAssigneeUpdated extends TaskDetailsEvent {
  const TaskAssigneeUpdated({required this.taskId, this.assignedTo});

  final String taskId;
  final String? assignedTo;

  @override
  List<Object?> get props => [taskId, assignedTo];
}

class TaskArchiveRequested extends TaskDetailsEvent {
  const TaskArchiveRequested(this.taskId);

  final String taskId;

  @override
  List<Object?> get props => [taskId];
}

enum TaskDetailsStatus {
  initial,
  loading,
  loaded,
  updating,
  archived,
  failure,
}

class TaskDetailsState extends Equatable {
  const TaskDetailsState({
    this.status = TaskDetailsStatus.initial,
    this.task,
    this.projectMembers = const [],
    this.errorMessage,
  });

  final TaskDetailsStatus status;
  final TaskModel? task;
  final List<ProjectMemberModel> projectMembers;
  final String? errorMessage;

  TaskDetailsState copyWith({
    TaskDetailsStatus? status,
    TaskModel? task,
    List<ProjectMemberModel>? projectMembers,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TaskDetailsState(
      status: status ?? this.status,
      task: task ?? this.task,
      projectMembers: projectMembers ?? this.projectMembers,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, task, projectMembers, errorMessage];
}

class TaskDetailsBloc extends Bloc<TaskDetailsEvent, TaskDetailsState> {
  TaskDetailsBloc({
    required TasksRepository tasksRepository,
    required ProjectsRepository projectsRepository,
  })  : _tasksRepository = tasksRepository,
        _projectsRepository = projectsRepository,
        super(const TaskDetailsState()) {
    on<TaskDetailsRequested>(_onRequested);
    on<TaskStatusUpdated>(_onStatusUpdated);
    on<TaskAssigneeUpdated>(_onAssigneeUpdated);
    on<TaskArchiveRequested>(_onArchiveRequested);
  }

  final TasksRepository _tasksRepository;
  final ProjectsRepository _projectsRepository;

  Future<void> _onRequested(
    TaskDetailsRequested event,
    Emitter<TaskDetailsState> emit,
  ) async {
    emit(state.copyWith(status: TaskDetailsStatus.loading, clearError: true));
    try {
      final task = await _tasksRepository.getTaskById(event.taskId);
      List<ProjectMemberModel> members = const [];
      try {
        final project =
            await _projectsRepository.getProjectById(task.project.id);
        members = project.members;
      } catch (_) {}
      emit(state.copyWith(
        status: TaskDetailsStatus.loaded,
        task: task,
        projectMembers: members,
      ));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: TaskDetailsStatus.failure,
        errorMessage: f.message,
      ));
    }
  }

  Future<void> _onStatusUpdated(
    TaskStatusUpdated event,
    Emitter<TaskDetailsState> emit,
  ) async {
    emit(state.copyWith(status: TaskDetailsStatus.updating, clearError: true));
    try {
      final updated =
          await _tasksRepository.updateTaskStatus(event.taskId, event.status);
      emit(state.copyWith(status: TaskDetailsStatus.loaded, task: updated));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: TaskDetailsStatus.loaded,
        errorMessage: f.message,
      ));
    }
  }

  Future<void> _onAssigneeUpdated(
    TaskAssigneeUpdated event,
    Emitter<TaskDetailsState> emit,
  ) async {
    emit(state.copyWith(status: TaskDetailsStatus.updating, clearError: true));
    try {
      final updated =
          await _tasksRepository.assignTask(event.taskId, event.assignedTo);
      emit(state.copyWith(status: TaskDetailsStatus.loaded, task: updated));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: TaskDetailsStatus.loaded,
        errorMessage: f.message,
      ));
    }
  }

  Future<void> _onArchiveRequested(
    TaskArchiveRequested event,
    Emitter<TaskDetailsState> emit,
  ) async {
    emit(state.copyWith(status: TaskDetailsStatus.updating, clearError: true));
    try {
      await _tasksRepository.archiveTask(event.taskId);
      emit(state.copyWith(status: TaskDetailsStatus.archived));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: TaskDetailsStatus.loaded,
        errorMessage: f.message,
      ));
    }
  }
}
