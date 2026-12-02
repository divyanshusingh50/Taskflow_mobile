import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/features/activity/data/models/activity_log_model.dart';
import 'package:taskflow_mobile/features/activity/data/repositories/activity_repository.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';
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
  const TaskStatusUpdated({
    required this.taskId,
    required this.status,
    this.actorUserId,
  });

  final String taskId;
  final TaskStatus status;
  final String? actorUserId;

  @override
  List<Object?> get props => [taskId, status, actorUserId];
}

class TaskAssigneeUpdated extends TaskDetailsEvent {
  const TaskAssigneeUpdated({
    required this.taskId,
    this.assignedTo,
    this.actorUserId,
  });

  final String taskId;
  final String? assignedTo;
  final String? actorUserId;

  @override
  List<Object?> get props => [taskId, assignedTo, actorUserId];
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
    this.assignableUsers = const [],
    this.activities = const [],
    this.errorMessage,
    this.isNotFound = false,
  });

  final TaskDetailsStatus status;
  final TaskModel? task;
  final List<UserSummaryModel> assignableUsers;
  final List<ActivityLogModel> activities;
  final String? errorMessage;
  final bool isNotFound;

  TaskDetailsState copyWith({
    TaskDetailsStatus? status,
    TaskModel? task,
    List<UserSummaryModel>? assignableUsers,
    List<ActivityLogModel>? activities,
    String? errorMessage,
    bool clearError = false,
    bool? isNotFound,
  }) {
    return TaskDetailsState(
      status: status ?? this.status,
      task: task ?? this.task,
      assignableUsers: assignableUsers ?? this.assignableUsers,
      activities: activities ?? this.activities,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isNotFound: isNotFound ?? this.isNotFound,
    );
  }

  @override
  List<Object?> get props => [
        status,
        task,
        assignableUsers,
        activities,
        errorMessage,
        isNotFound,
      ];
}

class TaskDetailsBloc extends Bloc<TaskDetailsEvent, TaskDetailsState> {
  TaskDetailsBloc({
    required TasksRepository tasksRepository,
    required ProjectsRepository projectsRepository,
    required ActivityRepository activityRepository,
  })  : _tasksRepository = tasksRepository,
        _projectsRepository = projectsRepository,
        _activityRepository = activityRepository,
        super(const TaskDetailsState()) {
    on<TaskDetailsRequested>(_onRequested);
    on<TaskStatusUpdated>(_onStatusUpdated);
    on<TaskAssigneeUpdated>(_onAssigneeUpdated);
    on<TaskArchiveRequested>(_onArchiveRequested);
  }

  final TasksRepository _tasksRepository;
  final ProjectsRepository _projectsRepository;
  final ActivityRepository _activityRepository;

  Future<void> _onRequested(
    TaskDetailsRequested event,
    Emitter<TaskDetailsState> emit,
  ) async {
    emit(state.copyWith(
      status: TaskDetailsStatus.loading,
      clearError: true,
      isNotFound: false,
    ));
    try {
      final task = await _tasksRepository.getTaskById(event.taskId);
      final byId = <String, UserSummaryModel>{};
      if (task.project.id.isNotEmpty) {
        try {
          final project =
              await _projectsRepository.getProjectById(task.project.id);
          if (project.owner.id.isNotEmpty) {
            byId[project.owner.id] = project.owner;
          }
          for (final m in project.members) {
            if (m.user.id.isNotEmpty) byId[m.user.id] = m.user;
          }
        } catch (_) {}
      }
      List<ActivityLogModel> activities = const [];
      try {
        final actPage = await _activityRepository.getActivity(
          taskId: event.taskId,
          limit: 20,
        );
        activities = actPage.items;
      } catch (_) {}

      emit(state.copyWith(
        status: TaskDetailsStatus.loaded,
        task: task,
        assignableUsers: byId.values.toList(),
        activities: activities,
        isNotFound: false,
      ));
    } on NotFoundFailure catch (f) {
      emit(state.copyWith(
        status: TaskDetailsStatus.failure,
        errorMessage: f.message,
        isNotFound: true,
      ));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: TaskDetailsStatus.failure,
        errorMessage: f.message,
        isNotFound: false,
      ));
    }
  }

  Future<void> _onStatusUpdated(
    TaskStatusUpdated event,
    Emitter<TaskDetailsState> emit,
  ) async {
    final prevStatus = state.task?.status;
    emit(state.copyWith(status: TaskDetailsStatus.updating, clearError: true));
    try {
      final updated =
          await _tasksRepository.updateTaskStatus(event.taskId, event.status);
      try {
        await _activityRepository.logActivity(
          CreateActivityRequest(
            project: updated.project.id,
            task: updated.id,
            action: event.status == TaskStatus.completed
                ? ActivityAction.completed
                : ActivityAction.statusChanged,
            entityType: ActivityEntityType.task,
            description:
                'Changed "${updated.title}" status to ${event.status.label}',
            metadata: {
              if (prevStatus != null) 'previousStatus': prevStatus.apiValue,
              'newStatus': event.status.apiValue,
            },
          ),
        );
      } catch (_) {}
      final actPage = await _activityRepository
          .getActivity(taskId: event.taskId, limit: 20)
          .catchError(
            (_) => PaginatedResponse<ActivityLogModel>(
              items: state.activities,
              meta: PaginationMeta.empty(),
            ),
          );
      emit(state.copyWith(
        status: TaskDetailsStatus.loaded,
        task: updated,
        activities: actPage.items,
      ));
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
      try {
        await _activityRepository.logActivity(
          CreateActivityRequest(
            project: updated.project.id,
            task: updated.id,
            action: ActivityAction.assigned,
            entityType: ActivityEntityType.task,
            description: updated.assignedTo != null
                ? 'Assigned "${updated.title}" to ${updated.assignedTo!.name}'
                : 'Unassigned "${updated.title}"',
          ),
        );
      } catch (_) {}
      final actPage = await _activityRepository
          .getActivity(taskId: event.taskId, limit: 20)
          .catchError(
            (_) => PaginatedResponse<ActivityLogModel>(
              items: state.activities,
              meta: PaginationMeta.empty(),
            ),
          );
      emit(state.copyWith(
        status: TaskDetailsStatus.loaded,
        task: updated,
        activities: actPage.items,
      ));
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
