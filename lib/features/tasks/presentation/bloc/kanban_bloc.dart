import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/features/tasks/data/models/task_model.dart';
import 'package:taskflow_mobile/features/tasks/data/repositories/tasks_repository.dart';

sealed class KanbanEvent extends Equatable {
  const KanbanEvent();

  @override
  List<Object?> get props => [];
}

class KanbanRequested extends KanbanEvent {
  const KanbanRequested({this.projectId});

  final String? projectId;

  @override
  List<Object?> get props => [projectId];
}

class KanbanTaskMoved extends KanbanEvent {
  const KanbanTaskMoved({
    required this.taskId,
    required this.targetStatus,
  });

  final String taskId;
  final TaskStatus targetStatus;

  @override
  List<Object?> get props => [taskId, targetStatus];
}

enum KanbanLoadStatus { initial, loading, loaded, empty, failure }

class KanbanState extends Equatable {
  const KanbanState({
    this.status = KanbanLoadStatus.initial,
    this.tasks = const [],
    this.projectId,
    this.errorMessage,
  });

  final KanbanLoadStatus status;
  final List<TaskModel> tasks;
  final String? projectId;
  final String? errorMessage;

  List<TaskModel> tasksFor(TaskStatus taskStatus) =>
      tasks.where((t) => t.status == taskStatus).toList();

  KanbanState copyWith({
    KanbanLoadStatus? status,
    List<TaskModel>? tasks,
    String? projectId,
    bool clearProjectId = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return KanbanState(
      status: status ?? this.status,
      tasks: tasks ?? this.tasks,
      projectId: clearProjectId ? null : (projectId ?? this.projectId),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, tasks, projectId, errorMessage];
}

class KanbanBloc extends Bloc<KanbanEvent, KanbanState> {
  KanbanBloc({required TasksRepository tasksRepository})
      : _tasksRepository = tasksRepository,
        super(const KanbanState()) {
    on<KanbanRequested>(_onRequested);
    on<KanbanTaskMoved>(_onTaskMoved);
  }

  final TasksRepository _tasksRepository;

  Future<void> _onRequested(
    KanbanRequested event,
    Emitter<KanbanState> emit,
  ) async {
    emit(state.copyWith(
      status: KanbanLoadStatus.loading,
      projectId: event.projectId,
      clearProjectId: event.projectId == null,
      clearError: true,
    ));
    try {
      final result = await _tasksRepository.getTasks(
        projectId: event.projectId,
        limit: 100,
      );
      emit(state.copyWith(
        status: result.items.isEmpty
            ? KanbanLoadStatus.empty
            : KanbanLoadStatus.loaded,
        tasks: result.items,
      ));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: KanbanLoadStatus.failure,
        errorMessage: f.message,
      ));
    }
  }

  Future<void> _onTaskMoved(
    KanbanTaskMoved event,
    Emitter<KanbanState> emit,
  ) async {
    final previous = List<TaskModel>.from(state.tasks);
    final idx = previous.indexWhere((t) => t.id == event.taskId);
    if (idx == -1 || previous[idx].status == event.targetStatus) return;

    // Optimistic update
    final optimistic = List<TaskModel>.from(previous);
    optimistic[idx] = optimistic[idx].copyWith(status: event.targetStatus);
    emit(state.copyWith(tasks: optimistic, clearError: true));

    try {
      final updated =
          await _tasksRepository.updateTaskStatus(event.taskId, event.targetStatus);
      final reconciled = List<TaskModel>.from(state.tasks);
      final targetIdx = reconciled.indexWhere((t) => t.id == event.taskId);
      if (targetIdx != -1) {
        reconciled[targetIdx] = updated;
      }
      emit(state.copyWith(tasks: reconciled));
    } on Failure catch (f) {
      // Rollback on failure
      emit(state.copyWith(tasks: previous, errorMessage: f.message));
    } catch (e) {
      emit(state.copyWith(
        tasks: previous,
        errorMessage: Failure.fromException(e).message,
      ));
    }
  }
}
