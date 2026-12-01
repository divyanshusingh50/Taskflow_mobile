import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:taskflow_mobile/core/constants/app_constants.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/features/activity/data/models/activity_log_model.dart';
import 'package:taskflow_mobile/features/activity/data/repositories/activity_repository.dart';
import 'package:taskflow_mobile/features/projects/data/models/project_model.dart';
import 'package:taskflow_mobile/features/projects/data/repositories/projects_repository.dart';

sealed class ProjectsEvent extends Equatable {
  const ProjectsEvent();

  @override
  List<Object?> get props => [];
}

class ProjectsRequested extends ProjectsEvent {
  const ProjectsRequested({this.refresh = false});

  final bool refresh;

  @override
  List<Object?> get props => [refresh];
}

class ProjectsNextPageRequested extends ProjectsEvent {
  const ProjectsNextPageRequested();
}

class ProjectsSearchChanged extends ProjectsEvent {
  const ProjectsSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

class ProjectsStatusFilterChanged extends ProjectsEvent {
  const ProjectsStatusFilterChanged(this.status);

  final ProjectStatus? status;

  @override
  List<Object?> get props => [status];
}

class ProjectSaved extends ProjectsEvent {
  const ProjectSaved({
    this.projectId,
    required this.name,
    this.description,
    this.ownerId,
    this.color,
    this.status,
  });

  final String? projectId;
  final String name;
  final String? description;
  final String? ownerId;
  final String? color;
  final ProjectStatus? status;

  @override
  List<Object?> get props =>
      [projectId, name, description, ownerId, color, status];
}

class ProjectsReset extends ProjectsEvent {
  const ProjectsReset();
}

enum ProjectsLoadStatus {
  initial,
  loading,
  loaded,
  empty,
  failure,
  submitting,
  submitted,
}

class ProjectsState extends Equatable {
  const ProjectsState({
    this.status = ProjectsLoadStatus.initial,
    this.items = const [],
    this.meta,
    this.search = '',
    this.statusFilter = ProjectStatus.active,
    this.isLoadingMore = false,
    this.errorMessage,
    this.lastSavedProject,
  });

  final ProjectsLoadStatus status;
  final List<ProjectModel> items;
  final PaginationMeta? meta;
  final String search;
  final ProjectStatus? statusFilter;
  final bool isLoadingMore;
  final String? errorMessage;
  final ProjectModel? lastSavedProject;

  bool get hasMore => meta?.hasNextPage ?? false;

  ProjectsState copyWith({
    ProjectsLoadStatus? status,
    List<ProjectModel>? items,
    PaginationMeta? meta,
    String? search,
    ProjectStatus? statusFilter,
    bool clearStatusFilter = false,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
    ProjectModel? lastSavedProject,
    bool clearLastSaved = false,
  }) {
    return ProjectsState(
      status: status ?? this.status,
      items: items ?? this.items,
      meta: meta ?? this.meta,
      search: search ?? this.search,
      statusFilter:
          clearStatusFilter ? null : (statusFilter ?? this.statusFilter),
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      lastSavedProject: clearLastSaved
          ? null
          : (lastSavedProject ?? this.lastSavedProject),
    );
  }

  @override
  List<Object?> get props => [
        status,
        items,
        meta,
        search,
        statusFilter,
        isLoadingMore,
        errorMessage,
        lastSavedProject,
      ];
}

class ProjectsBloc extends Bloc<ProjectsEvent, ProjectsState> {
  ProjectsBloc({
    required ProjectsRepository projectsRepository,
    ActivityRepository? activityRepository,
  })  : _projectsRepository = projectsRepository,
        _activityRepository = activityRepository,
        super(const ProjectsState()) {
    on<ProjectsRequested>(_onRequested);
    on<ProjectsNextPageRequested>(_onNextPage);
    on<ProjectsSearchChanged>(_onSearchChanged);
    on<ProjectsStatusFilterChanged>(_onStatusFilterChanged);
    on<ProjectSaved>(_onProjectSaved);
    on<ProjectsReset>((_, emit) => emit(const ProjectsState()));
  }

  final ProjectsRepository _projectsRepository;
  final ActivityRepository? _activityRepository;

  Future<void> _onRequested(
    ProjectsRequested event,
    Emitter<ProjectsState> emit,
  ) async {
    if (!event.refresh || state.items.isEmpty) {
      emit(state.copyWith(
        status: ProjectsLoadStatus.loading,
        clearError: true,
        clearLastSaved: true,
      ));
    }
    await _loadPage(1, emit, append: false);
  }

  Future<void> _onNextPage(
    ProjectsNextPageRequested event,
    Emitter<ProjectsState> emit,
  ) async {
    if (state.isLoadingMore || !state.hasMore) return;
    final nextPage = (state.meta?.page ?? 1) + 1;
    emit(state.copyWith(isLoadingMore: true, clearError: true));
    await _loadPage(nextPage, emit, append: true);
  }

  Future<void> _onSearchChanged(
    ProjectsSearchChanged event,
    Emitter<ProjectsState> emit,
  ) async {
    emit(state.copyWith(
      search: event.query,
      status: ProjectsLoadStatus.loading,
      clearError: true,
    ));
    await _loadPage(1, emit, append: false);
  }

  Future<void> _onStatusFilterChanged(
    ProjectsStatusFilterChanged event,
    Emitter<ProjectsState> emit,
  ) async {
    emit(state.copyWith(
      statusFilter: event.status,
      clearStatusFilter: event.status == null,
      status: ProjectsLoadStatus.loading,
      clearError: true,
    ));
    await _loadPage(1, emit, append: false);
  }

  Future<void> _loadPage(
    int page,
    Emitter<ProjectsState> emit, {
    required bool append,
  }) async {
    try {
      final result = await _projectsRepository.getProjects(
        page: page,
        limit: AppConstants.defaultPageSize,
        search: state.search,
        status: state.statusFilter,
      );
      final updatedItems =
          append ? [...state.items, ...result.items] : result.items;
      emit(state.copyWith(
        status: updatedItems.isEmpty
            ? ProjectsLoadStatus.empty
            : ProjectsLoadStatus.loaded,
        items: updatedItems,
        meta: result.meta,
        isLoadingMore: false,
      ));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: state.items.isEmpty
            ? ProjectsLoadStatus.failure
            : ProjectsLoadStatus.loaded,
        isLoadingMore: false,
        errorMessage: f.message,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: state.items.isEmpty
            ? ProjectsLoadStatus.failure
            : ProjectsLoadStatus.loaded,
        isLoadingMore: false,
        errorMessage: Failure.fromException(e).message,
      ));
    }
  }

  Future<void> _onProjectSaved(
    ProjectSaved event,
    Emitter<ProjectsState> emit,
  ) async {
    emit(state.copyWith(
      status: ProjectsLoadStatus.submitting,
      clearError: true,
      clearLastSaved: true,
    ));
    try {
      final trimmedName = event.name.trim();
      final trimmedDesc = event.description?.trim() ?? '';
      final effectiveDesc = trimmedDesc.isEmpty ? trimmedName : trimmedDesc;

      final saved = event.projectId == null
          ? await _projectsRepository.createProject(
              ProjectCreateRequest(
                name: trimmedName,
                description: effectiveDesc,
                owner: (event.ownerId != null && event.ownerId!.isNotEmpty)
                    ? event.ownerId
                    : null,
                members: event.ownerId != null && event.ownerId!.isNotEmpty
                    ? [event.ownerId!]
                    : null,
                color: event.color,
                status: event.status ?? ProjectStatus.active,
              ),
            )
          : await _projectsRepository.updateProject(
              event.projectId!,
              ProjectUpdateRequest(
                name: trimmedName,
                description: effectiveDesc,
                color: event.color,
                status: event.status,
              ),
            );

      if (_activityRepository != null) {
        try {
          await _activityRepository.logActivity(
            CreateActivityRequest(
              project: saved.id,
              action: event.projectId == null
                  ? ActivityAction.created
                  : ActivityAction.updated,
              entityType: ActivityEntityType.project,
              description: event.projectId == null
                  ? 'Created project "${saved.name}"'
                  : 'Updated project "${saved.name}"',
            ),
          );
        } catch (_) {}
      }

      emit(state.copyWith(
        status: ProjectsLoadStatus.submitted,
        lastSavedProject: saved,
      ));
      await _loadPage(1, emit, append: false);
    } on Failure catch (f) {
      emit(state.copyWith(
        status: ProjectsLoadStatus.failure,
        errorMessage: f.message,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: ProjectsLoadStatus.failure,
        errorMessage: Failure.fromException(e).message,
      ));
    }
  }
}
