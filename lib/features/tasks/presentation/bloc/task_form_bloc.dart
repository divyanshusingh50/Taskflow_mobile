import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/features/activity/data/models/activity_log_model.dart';
import 'package:taskflow_mobile/features/activity/data/repositories/activity_repository.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';
import 'package:taskflow_mobile/features/profile/data/repositories/profile_repository.dart';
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
    required this.createdBy,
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
  final String createdBy;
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
        createdBy,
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
    this.assignableUsers = const [],
    this.selectedProjectId,
    this.existingTask,
    this.savedTask,
    this.errorMessage,
  });

  final TaskFormStatus status;
  final List<ProjectModel> projects;
  final List<UserSummaryModel> assignableUsers;
  final String? selectedProjectId;
  final TaskModel? existingTask;
  final TaskModel? savedTask;
  final String? errorMessage;

  TaskFormState copyWith({
    TaskFormStatus? status,
    List<ProjectModel>? projects,
    List<UserSummaryModel>? assignableUsers,
    String? selectedProjectId,
    TaskModel? existingTask,
    TaskModel? savedTask,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TaskFormState(
      status: status ?? this.status,
      projects: projects ?? this.projects,
      assignableUsers: assignableUsers ?? this.assignableUsers,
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
        assignableUsers,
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
    required ProfileRepository profileRepository,
    ActivityRepository? activityRepository,
  })  : _tasksRepository = tasksRepository,
        _projectsRepository = projectsRepository,
        _profileRepository = profileRepository,
        _activityRepository = activityRepository,
        super(const TaskFormState()) {
    on<TaskFormInitialized>(_onInitialized);
    on<TaskFormProjectSelected>(_onProjectSelected);
    on<TaskFormSubmitted>(_onSubmitted);
  }

  final TasksRepository _tasksRepository;
  final ProjectsRepository _projectsRepository;
  final ProfileRepository _profileRepository;
  final ActivityRepository? _activityRepository;

  Future<List<UserSummaryModel>> _resolveAssignableUsers(
    String projectId,
  ) async {
    final detail = await _projectsRepository.getProjectById(projectId);
    final byId = <String, UserSummaryModel>{
      if (detail.owner.id.isNotEmpty) detail.owner.id: detail.owner,
      for (final m in detail.members)
        if (m.user.id.isNotEmpty) m.user.id: m.user,
    };
    if (byId.isEmpty) {
      try {
        final users = await _profileRepository.getAllUsers();
        for (final u in users) {
          byId[u.id] = u.toSummary();
        }
      } catch (_) {}
    }
    return byId.values.toList();
  }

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

      List<UserSummaryModel> users = const [];
      if (targetProjectId != null && targetProjectId.isNotEmpty) {
        users = await _resolveAssignableUsers(targetProjectId);
      }

      emit(state.copyWith(
        status: TaskFormStatus.ready,
        projects: projectsPage.items,
        assignableUsers: users,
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
      final users = await _resolveAssignableUsers(event.projectId);
      emit(state.copyWith(assignableUsers: users));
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
      final trimmedTitle = event.title.trim();
      final trimmedDesc = event.description?.trim() ?? '';
      final effectiveDesc = trimmedDesc.isEmpty ? trimmedTitle : trimmedDesc;

      final saved = event.taskId == null
          ? await _tasksRepository.createTask(
              TaskCreateRequest(
                title: trimmedTitle,
                description: effectiveDesc,
                projectId: event.projectId,
                createdBy: event.createdBy,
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
                title: trimmedTitle,
                description: effectiveDesc,
                assignedTo: event.assignedTo,
                priority: event.priority,
                status: event.status,
                dueDate: event.dueDate?.toUtc(),
                tags: event.tags,
              ),
            );

      if (_activityRepository != null && event.createdBy.isNotEmpty) {
        try {
          await _activityRepository.logActivity(
            CreateActivityRequest(
              user: event.createdBy,
              project: saved.project.id,
              task: saved.id,
              action: event.taskId == null
                  ? ActivityAction.created
                  : ActivityAction.updated,
              entityType: ActivityEntityType.task,
              description: event.taskId == null
                  ? 'Created task "${saved.title}"'
                  : 'Updated task "${saved.title}"',
            ),
          );
        } catch (_) {}
      }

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
