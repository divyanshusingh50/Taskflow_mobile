import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:taskflow_mobile/core/constants/app_constants.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/features/activity/data/models/activity_log_model.dart';
import 'package:taskflow_mobile/features/activity/data/repositories/activity_repository.dart';

sealed class ActivityEvent extends Equatable {
  const ActivityEvent();

  @override
  List<Object?> get props => [];
}

class ActivityRequested extends ActivityEvent {
  const ActivityRequested({
    this.projectId,
    this.taskId,
    this.userId,
    this.action,
    this.entityType,
    this.refresh = false,
  });

  final String? projectId;
  final String? taskId;
  final String? userId;
  final ActivityAction? action;
  final ActivityEntityType? entityType;
  final bool refresh;

  @override
  List<Object?> get props =>
      [projectId, taskId, userId, action, entityType, refresh];
}

class ActivityNextPageRequested extends ActivityEvent {
  const ActivityNextPageRequested();
}

enum ActivityLoadStatus { initial, loading, loaded, empty, failure }

class ActivityState extends Equatable {
  const ActivityState({
    this.status = ActivityLoadStatus.initial,
    this.items = const [],
    this.meta,
    this.projectId,
    this.taskId,
    this.userId,
    this.actionFilter,
    this.entityTypeFilter,
    this.isLoadingMore = false,
    this.errorMessage,
  });

  final ActivityLoadStatus status;
  final List<ActivityLogModel> items;
  final PaginationMeta? meta;
  final String? projectId;
  final String? taskId;
  final String? userId;
  final ActivityAction? actionFilter;
  final ActivityEntityType? entityTypeFilter;
  final bool isLoadingMore;
  final String? errorMessage;

  bool get hasMore => meta?.hasNextPage ?? false;

  ActivityState copyWith({
    ActivityLoadStatus? status,
    List<ActivityLogModel>? items,
    PaginationMeta? meta,
    String? projectId,
    String? taskId,
    String? userId,
    ActivityAction? actionFilter,
    bool clearActionFilter = false,
    ActivityEntityType? entityTypeFilter,
    bool clearEntityTypeFilter = false,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ActivityState(
      status: status ?? this.status,
      items: items ?? this.items,
      meta: meta ?? this.meta,
      projectId: projectId ?? this.projectId,
      taskId: taskId ?? this.taskId,
      userId: userId ?? this.userId,
      actionFilter:
          clearActionFilter ? null : (actionFilter ?? this.actionFilter),
      entityTypeFilter: clearEntityTypeFilter
          ? null
          : (entityTypeFilter ?? this.entityTypeFilter),
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        items,
        meta,
        projectId,
        taskId,
        userId,
        actionFilter,
        entityTypeFilter,
        isLoadingMore,
        errorMessage,
      ];
}

class ActivityBloc extends Bloc<ActivityEvent, ActivityState> {
  ActivityBloc({required ActivityRepository activityRepository})
      : _activityRepository = activityRepository,
        super(const ActivityState()) {
    on<ActivityRequested>(_onRequested);
    on<ActivityNextPageRequested>(_onNextPage);
  }

  final ActivityRepository _activityRepository;

  Future<void> _onRequested(
    ActivityRequested event,
    Emitter<ActivityState> emit,
  ) async {
    if (!event.refresh || state.items.isEmpty) {
      emit(state.copyWith(
        status: ActivityLoadStatus.loading,
        projectId: event.projectId,
        taskId: event.taskId,
        userId: event.userId,
        actionFilter: event.action,
        clearActionFilter: event.action == null,
        entityTypeFilter: event.entityType,
        clearEntityTypeFilter: event.entityType == null,
        clearError: true,
      ));
    }
    try {
      final result = await _activityRepository.getActivity(
        page: 1,
        limit: AppConstants.defaultPageSize,
        projectId: event.projectId ?? state.projectId,
        taskId: event.taskId ?? state.taskId,
        userId: event.userId ?? state.userId,
        action: event.action,
        entityType: event.entityType,
      );
      emit(state.copyWith(
        status: result.items.isEmpty
            ? ActivityLoadStatus.empty
            : ActivityLoadStatus.loaded,
        items: result.items,
        meta: result.meta,
        isLoadingMore: false,
      ));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: state.items.isEmpty
            ? ActivityLoadStatus.failure
            : ActivityLoadStatus.loaded,
        isLoadingMore: false,
        errorMessage: f.message,
      ));
    }
  }

  Future<void> _onNextPage(
    ActivityNextPageRequested event,
    Emitter<ActivityState> emit,
  ) async {
    if (state.isLoadingMore || !state.hasMore) return;
    final nextPage = (state.meta?.page ?? 1) + 1;
    emit(state.copyWith(isLoadingMore: true, clearError: true));
    try {
      final result = await _activityRepository.getActivity(
        page: nextPage,
        limit: AppConstants.defaultPageSize,
        projectId: state.projectId,
        taskId: state.taskId,
        userId: state.userId,
        action: state.actionFilter,
        entityType: state.entityTypeFilter,
      );
      emit(state.copyWith(
        status: ActivityLoadStatus.loaded,
        items: [...state.items, ...result.items],
        meta: result.meta,
        isLoadingMore: false,
      ));
    } on Failure catch (f) {
      emit(state.copyWith(isLoadingMore: false, errorMessage: f.message));
    }
  }
}
