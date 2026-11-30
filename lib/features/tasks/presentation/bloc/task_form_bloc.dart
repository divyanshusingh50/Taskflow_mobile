import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/features/projects/data/models/project_model.dart';
import 'package:taskflow_mobile/features/projects/data/repositories/projects_repository.dart';
import 'package:taskflow_mobile/features/tasks/data/models/task_model.dart';
import 'package:taskflow_mobile/features/tasks/data/repositories/tasks_repository.dart';

sealed class TaskFormEvent extends Equatable {
  const TaskFormEvent();

  @override
  List<Object?> get props => [];
}

class TaskFormInitialized extends TaskFormEvent {
  const TaskFormInitialized({this.taskId, this.initialProjectId});

  final String? taskId;
  final String? initialProjectId;

  @override
  List<Object?> get props => [taskId, initialProjectId];
}

class TaskFormProjectSelected extends TaskFormEvent {
  const TaskFormProjectSelected(this.projectId);

  final String projectId;

  @override
  List<Object?> get props => [projectId];
}

class TaskFormSubmitted extends TaskFormEvent {
  const TaskFormSubmitted({
    this.taskId,
    required this.title,
    this.description,
    required this.projectId,
    this.assignedTo,
    required this.priority,
    required this.status,
    this.dueDate,
    this.tags = const [],
  });

  final String? taskId;
  final String title;
  final String? description;
  final String projectId;
  final String? assignedTo;
  final TaskPriority priority;
  final TaskStatus status;
  final DateTime? dueDate;
  final List<String> tags;

  @override
  List<Object?> get props => [
        taskId,
        title,
        description,
        projectId,
        assignedTo,
        priority,
        status,
        dueDate,
        tags,
      ];
}

enum TaskFormStatus { initial, loading, ready, submitting, saved, failure }

class TaskFormState extends Equatable {
  const TaskFormState({
    this.status = TaskFormStatus.initial,
    this.projects = const [],
    this.members = const [],
    this.selectedProjectId,
    this.existingTask,
    this.savedTask,
    this.errorMessage,
  });

  final TaskFormStatus status;
  final List<ProjectModel> projects;
  final List<ProjectMemberModel> members;
  final String? selectedProjectId;
  final TaskModel? existingTask;
  final TaskModel? savedTask;
  final String? errorMessage;

  TaskFormState copyWith({
    TaskFormStatus? status,
    List<ProjectModel>? projects,
    List<ProjectMemberModel>? members,
    String? selectedProjectId,
    TaskModel? existingTask,
    TaskModel? savedTask,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TaskFormState(
      status: status ?? this.status,
      projects: projects ?? this.projects,
      members: members ?? this.members,
      selectedProjectId: selectedProjectId ?? this.selectedProjectId,
      existingTask: existingTask ?? this.existingTask,
      savedTask: savedTask ?? this.savedTask,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        projects,
        members,
        selectedProjectId,
        existingTask,
        savedTask,
        errorMessage,
      ];
}

class TaskFormBloc extends Bloc<TaskFormEvent, TaskFormState> {
  TaskFormBloc({
    required TasksRepository tasksRepository,
    required ProjectsRepository projectsRepository,
  })  : _tasksRepository = tasksRepository,
        _projectsRepository = projectsRepository,
        super(const TaskFormState()) {
    on<TaskFormInitialized>(_onInitialized);
    on<TaskFormProjectSelected>(_onProjectSelected);
    on<TaskFormSubmitted>(_onSubmitted);
  }

  final TasksRepository _tasksRepository;
  final ProjectsRepository _projectsRepository;

  Future<void> _onInitialized(
    TaskFormInitialized event,
    Emitter<TaskFormState> emit,
  ) async {
    emit(state.copyWith(status: TaskFormStatus.loading, clearError: true));
    try {
      final projectsPage = await _projectsRepository.getProjects(
        limit: 100,
        status: ProjectStatus.active,
      );
      TaskModel? existingTask;
      String? targetProjectId = event.initialProjectId;
      if (event.taskId != null) {
        existingTask = await _tasksRepository.getTaskById(event.taskId!);
        targetProjectId = existingTask.project.id;
      } else if (targetProjectId == null && projectsPage.items.isNotEmpty) {
        targetProjectId = projectsPage.items.first.id;
      }

      List<ProjectMemberModel> members = const [];
      if (targetProjectId != null) {
        final detail =
            await _projectsRepository.getProjectById(targetProjectId);
        members = detail.members;
      }

      emit(state.copyWith(
        status: TaskFormStatus.ready,
        projects: projectsPage.items,
        members: members,
        selectedProjectId: targetProjectId,
        existingTask: existingTask,
      ));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: TaskFormStatus.failure,
        errorMessage: f.message,
      ));
    }
  }

  Future<void> _onProjectSelected(
    TaskFormProjectSelected event,
    Emitter<TaskFormState> emit,
  ) async {
    emit(state.copyWith(selectedProjectId: event.projectId, clearError: true));
    try {
      final detail = await _projectsRepository.getProjectById(event.projectId);
      emit(state.copyWith(members: detail.members));
    } on Failure catch (f) {
      emit(state.copyWith(errorMessage: f.message));
    }
  }

  Future<void> _onSubmitted(
    TaskFormSubmitted event,
    Emitter<TaskFormState> emit,
  ) async {
    emit(state.copyWith(status: TaskFormStatus.submitting, clearError: true));
    try {
      final saved = event.taskId == null
          ? await _tasksRepository.createTask(
              TaskCreateRequest(
                title: event.title.trim(),
                description: event.description?.trim(),
                projectId: event.projectId,
                assignedTo: event.assignedTo,
                priority: event.priority,
                status: event.status,
                dueDate: event.dueDate?.toUtc(),
                tags: event.tags,
              ),
            )
          : await _tasksRepository.updateTask(
              event.taskId!,
              TaskUpdateRequest(
                title: event.title.trim(),
                description: event.description?.trim(),
                assignedTo: event.assignedTo,
                priority: event.priority,
                status: event.status,
                dueDate: event.dueDate?.toUtc(),
                tags: event.tags,
              ),
            );
      emit(state.copyWith(status: TaskFormStatus.saved, savedTask: saved));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: TaskFormStatus.ready,
        errorMessage: f.message,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: TaskFormStatus.ready,
        errorMessage: Failure.fromException(e).message,
      ));
    }
  }
}
