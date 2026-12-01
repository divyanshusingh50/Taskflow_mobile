import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:taskflow_mobile/core/constants/app_constants.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/features/tasks/data/models/task_model.dart';
import 'package:taskflow_mobile/features/tasks/data/repositories/tasks_repository.dart';

enum TaskQuickTab { all, todo, inProgress, completed, overdue }

class TaskFilterOptions extends Equatable {
  const TaskFilterOptions({
    this.projectId,
    this.status,
    this.priority,
    this.assignedTo,
    this.dueAfter,
    this.dueBefore,
    this.tags = const [],
    this.overdueOnly = false,
    this.sort = 'newest',
  });

  final String? projectId;
  final TaskStatus? status;
  final TaskPriority? priority;
  final String? assignedTo;
  final DateTime? dueAfter;
  final DateTime? dueBefore;
  final List<String> tags;
  final bool overdueOnly;
  final String sort;

  bool get hasActiveFilters =>
      projectId != null ||
      status != null ||
      priority != null ||
      assignedTo != null ||
      dueAfter != null ||
      dueBefore != null ||
      tags.isNotEmpty ||
      overdueOnly ||
      sort != 'newest';

  TaskFilterOptions copyWith({
    String? projectId,
    bool clearProjectId = false,
    TaskStatus? status,
    bool clearStatus = false,
    TaskPriority? priority,
    bool clearPriority = false,
    String? assignedTo,
    bool clearAssignedTo = false,
    DateTime? dueAfter,
    bool clearDueAfter = false,
    DateTime? dueBefore,
    bool clearDueBefore = false,
    List<String>? tags,
    bool? overdueOnly,
    String? sort,
  }) {
    return TaskFilterOptions(
      projectId: clearProjectId ? null : (projectId ?? this.projectId),
      status: clearStatus ? null : (status ?? this.status),
      priority: clearPriority ? null : (priority ?? this.priority),
      assignedTo: clearAssignedTo ? null : (assignedTo ?? this.assignedTo),
      dueAfter: clearDueAfter ? null : (dueAfter ?? this.dueAfter),
      dueBefore: clearDueBefore ? null : (dueBefore ?? this.dueBefore),
      tags: tags ?? this.tags,
      overdueOnly: overdueOnly ?? this.overdueOnly,
      sort: sort ?? this.sort,
    );
  }

  @override
  List<Object?> get props => [
        projectId,
        status,
        priority,
        assignedTo,
        dueAfter,
        dueBefore,
        tags,
        overdueOnly,
        sort,
      ];
}

sealed class TasksEvent extends Equatable {
  const TasksEvent();

  @override
  List<Object?> get props => [];
}

class TasksRequested extends TasksEvent {
  const TasksRequested({this.refresh = false});

  final bool refresh;

  @override
  List<Object?> get props => [refresh];
}

class TasksNextPageRequested extends TasksEvent {
  const TasksNextPageRequested();
}

class TasksSearchChanged extends TasksEvent {
  const TasksSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

class TasksQuickTabChanged extends TasksEvent {
  const TasksQuickTabChanged(this.tab);

  final TaskQuickTab tab;

  @override
  List<Object?> get props => [tab];
}

class TasksFiltersApplied extends TasksEvent {
  const TasksFiltersApplied(this.filters);

  final TaskFilterOptions filters;

  @override
  List<Object?> get props => [filters];
}

class TasksFiltersReset extends TasksEvent {
  const TasksFiltersReset();
}

class TaskQuickStatusUpdated extends TasksEvent {
  const TaskQuickStatusUpdated({
    required this.taskId,
    required this.status,
  });

  final String taskId;
  final TaskStatus status;

  @override
  List<Object?> get props => [taskId, status];
}

class TasksReset extends TasksEvent {
  const TasksReset();
}

enum TasksLoadStatus { initial, loading, loaded, empty, failure }

class TasksState extends Equatable {
  const TasksState({
    this.status = TasksLoadStatus.initial,
    this.items = const [],
    this.meta,
    this.search = '',
    this.quickTab = TaskQuickTab.all,
    this.filters = const TaskFilterOptions(),
    this.isLoadingMore = false,
    this.errorMessage,
  });

  final TasksLoadStatus status;
  final List<TaskModel> items;
  final PaginationMeta? meta;
  final String search;
  final TaskQuickTab quickTab;
  final TaskFilterOptions filters;
  final bool isLoadingMore;
  final String? errorMessage;

  bool get hasMore => meta?.hasNextPage ?? false;

  TasksState copyWith({
    TasksLoadStatus? status,
    List<TaskModel>? items,
    PaginationMeta? meta,
    String? search,
    TaskQuickTab? quickTab,
    TaskFilterOptions? filters,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TasksState(
      status: status ?? this.status,
      items: items ?? this.items,
      meta: meta ?? this.meta,
      search: search ?? this.search,
      quickTab: quickTab ?? this.quickTab,
      filters: filters ?? this.filters,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        items,
        meta,
        search,
        quickTab,
        filters,
        isLoadingMore,
        errorMessage,
      ];
}

class TasksBloc extends Bloc<TasksEvent, TasksState> {
  TasksBloc({required TasksRepository tasksRepository})
      : _tasksRepository = tasksRepository,
        super(const TasksState()) {
    on<TasksRequested>(_onRequested);
    on<TasksNextPageRequested>(_onNextPage);
    on<TasksSearchChanged>(_onSearchChanged);
    on<TasksQuickTabChanged>(_onQuickTabChanged);
    on<TasksFiltersApplied>(_onFiltersApplied);
    on<TasksFiltersReset>(_onFiltersReset);
    on<TaskQuickStatusUpdated>(_onQuickStatusUpdated);
    on<TasksReset>((_, emit) => emit(const TasksState()));
  }

  final TasksRepository _tasksRepository;

  Future<void> _onRequested(
    TasksRequested event,
    Emitter<TasksState> emit,
  ) async {
    if (!event.refresh || state.items.isEmpty) {
      emit(state.copyWith(status: TasksLoadStatus.loading, clearError: true));
    }
    await _loadPage(1, emit, append: false);
  }

  Future<void> _onNextPage(
    TasksNextPageRequested event,
    Emitter<TasksState> emit,
  ) async {
    if (state.isLoadingMore || !state.hasMore) return;
    final nextPage = (state.meta?.page ?? 1) + 1;
    emit(state.copyWith(isLoadingMore: true, clearError: true));
    await _loadPage(nextPage, emit, append: true);
  }

  Future<void> _onSearchChanged(
    TasksSearchChanged event,
    Emitter<TasksState> emit,
  ) async {
    emit(state.copyWith(
      search: event.query,
      status: TasksLoadStatus.loading,
      clearError: true,
    ));
    await _loadPage(1, emit, append: false);
  }

  Future<void> _onQuickTabChanged(
    TasksQuickTabChanged event,
    Emitter<TasksState> emit,
  ) async {
    final updatedFilters = switch (event.tab) {
      TaskQuickTab.all =>
        state.filters.copyWith(clearStatus: true, overdueOnly: false),
      TaskQuickTab.todo =>
        state.filters.copyWith(status: TaskStatus.todo, overdueOnly: false),
      TaskQuickTab.inProgress => state.filters
          .copyWith(status: TaskStatus.inProgress, overdueOnly: false),
      TaskQuickTab.completed => state.filters
          .copyWith(status: TaskStatus.completed, overdueOnly: false),
      TaskQuickTab.overdue =>
        state.filters.copyWith(clearStatus: true, overdueOnly: true),
    };
    emit(state.copyWith(
      quickTab: event.tab,
      filters: updatedFilters,
      status: TasksLoadStatus.loading,
      clearError: true,
    ));
    await _loadPage(1, emit, append: false);
  }

  Future<void> _onFiltersApplied(
    TasksFiltersApplied event,
    Emitter<TasksState> emit,
  ) async {
    final tab = event.filters.overdueOnly
        ? TaskQuickTab.overdue
        : switch (event.filters.status) {
            TaskStatus.todo => TaskQuickTab.todo,
            TaskStatus.inProgress => TaskQuickTab.inProgress,
            TaskStatus.completed => TaskQuickTab.completed,
            _ => TaskQuickTab.all,
          };
    emit(state.copyWith(
      filters: event.filters,
      quickTab: tab,
      status: TasksLoadStatus.loading,
      clearError: true,
    ));
    await _loadPage(1, emit, append: false);
  }

  Future<void> _onFiltersReset(
    TasksFiltersReset event,
    Emitter<TasksState> emit,
  ) async {
    emit(state.copyWith(
      filters: const TaskFilterOptions(),
      quickTab: TaskQuickTab.all,
      status: TasksLoadStatus.loading,
      clearError: true,
    ));
    await _loadPage(1, emit, append: false);
  }

  Future<void> _onQuickStatusUpdated(
    TaskQuickStatusUpdated event,
    Emitter<TasksState> emit,
  ) async {
    try {
      final updated =
          await _tasksRepository.updateTaskStatus(event.taskId, event.status);
      final updatedList = state.items
          .map((item) => item.id == event.taskId ? updated : item)
          .toList();
      emit(state.copyWith(items: updatedList));
    } on Failure catch (f) {
      emit(state.copyWith(errorMessage: f.message));
    }
  }

  Future<void> _loadPage(
    int page,
    Emitter<TasksState> emit, {
    required bool append,
  }) async {
    try {
      final f = state.filters;
      final dueBefore =
          f.overdueOnly && f.dueBefore == null ? DateTime.now().toUtc() : f.dueBefore;
      final result = await _tasksRepository.getTasks(
        page: page,
        limit: AppConstants.defaultPageSize,
        projectId: f.projectId,
        status: f.status,
        priority: f.priority,
        assignedTo: f.assignedTo,
        dueAfter: f.dueAfter,
        dueBefore: dueBefore,
        search: state.search,
        sort: f.sort,
        tags: f.tags,
      );
      final fetched = f.overdueOnly
          ? result.items.where((t) => t.status != TaskStatus.completed).toList()
          : result.items;
      final updatedItems =
          append ? [...state.items, ...fetched] : fetched;
      emit(state.copyWith(
        status: updatedItems.isEmpty
            ? TasksLoadStatus.empty
            : TasksLoadStatus.loaded,
        items: updatedItems,
        meta: result.meta,
        isLoadingMore: false,
      ));
    } on Failure catch (f) {
      emit(state.copyWith(
        status:
            state.items.isEmpty ? TasksLoadStatus.failure : TasksLoadStatus.loaded,
        isLoadingMore: false,
        errorMessage: f.message,
      ));
    } catch (e) {
      emit(state.copyWith(
        status:
            state.items.isEmpty ? TasksLoadStatus.failure : TasksLoadStatus.loaded,
        isLoadingMore: false,
        errorMessage: Failure.fromException(e).message,
      ));
    }
  }
}
