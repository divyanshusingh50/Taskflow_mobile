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

sealed class ProjectMembersEvent extends Equatable {
  const ProjectMembersEvent();

  @override
  List<Object?> get props => [];
}

class ProjectMembersRequested extends ProjectMembersEvent {
  const ProjectMembersRequested(this.projectId);

  final String projectId;

  @override
  List<Object?> get props => [projectId];
}

class UserSearchRequested extends ProjectMembersEvent {
  const UserSearchRequested({
    required this.projectId,
    required this.query,
  });

  final String projectId;
  final String query;

  @override
  List<Object?> get props => [projectId, query];
}

class MemberAdded extends ProjectMembersEvent {
  const MemberAdded({
    required this.projectId,
    required this.userId,
    this.actorUserId,
  });

  final String projectId;
  final String userId;
  final String? actorUserId;

  @override
  List<Object?> get props => [projectId, userId, actorUserId];
}

class MemberRemoved extends ProjectMembersEvent {
  const MemberRemoved({
    required this.projectId,
    required this.userId,
    this.actorUserId,
  });

  final String projectId;
  final String userId;
  final String? actorUserId;

  @override
  List<Object?> get props => [projectId, userId, actorUserId];
}

enum ProjectMembersStatus { initial, loading, loaded, submitting, failure }

class ProjectMembersState extends Equatable {
  const ProjectMembersState({
    this.status = ProjectMembersStatus.initial,
    this.project,
    this.searchResults = const [],
    this.isSearching = false,
    this.errorMessage,
    this.actionMessage,
  });

  final ProjectMembersStatus status;
  final ProjectModel? project;
  final List<UserSummaryModel> searchResults;
  final bool isSearching;
  final String? errorMessage;
  final String? actionMessage;

  ProjectMembersState copyWith({
    ProjectMembersStatus? status,
    ProjectModel? project,
    List<UserSummaryModel>? searchResults,
    bool? isSearching,
    String? errorMessage,
    bool clearError = false,
    String? actionMessage,
    bool clearActionMessage = false,
  }) {
    return ProjectMembersState(
      status: status ?? this.status,
      project: project ?? this.project,
      searchResults: searchResults ?? this.searchResults,
      isSearching: isSearching ?? this.isSearching,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      actionMessage:
          clearActionMessage ? null : (actionMessage ?? this.actionMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        project,
        searchResults,
        isSearching,
        errorMessage,
        actionMessage,
      ];
}

class ProjectMembersBloc
    extends Bloc<ProjectMembersEvent, ProjectMembersState> {
  ProjectMembersBloc({
    required ProjectsRepository projectsRepository,
    required ProfileRepository profileRepository,
    ActivityRepository? activityRepository,
  })  : _projectsRepository = projectsRepository,
        _profileRepository = profileRepository,
        _activityRepository = activityRepository,
        super(const ProjectMembersState()) {
    on<ProjectMembersRequested>(_onRequested);
    on<UserSearchRequested>(_onSearchRequested);
    on<MemberAdded>(_onMemberAdded);
    on<MemberRemoved>(_onMemberRemoved);
  }

  final ProjectsRepository _projectsRepository;
  final ProfileRepository _profileRepository;
  final ActivityRepository? _activityRepository;

  Future<List<UserSummaryModel>> _findAvailableUsers(
    ProjectModel? project,
    String query,
  ) async {
    final existingIds = <String>{
      if (project != null) project.owner.id,
      if (project != null) ...project.members.map((m) => m.user.id),
    };
    return _profileRepository.searchUsers(
      query: query,
      projectId: project?.id,
      excludeUserIds: existingIds,
    );
  }

  Future<void> _onRequested(
    ProjectMembersRequested event,
    Emitter<ProjectMembersState> emit,
  ) async {
    emit(state.copyWith(
      status: ProjectMembersStatus.loading,
      clearError: true,
      clearActionMessage: true,
    ));
    try {
      final project = await _projectsRepository.getProjectById(event.projectId);
      List<UserSummaryModel> available = const [];
      try {
        available = await _findAvailableUsers(project, '');
      } catch (_) {}
      emit(state.copyWith(
        status: ProjectMembersStatus.loaded,
        project: project,
        searchResults: available,
      ));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: ProjectMembersStatus.failure,
        errorMessage: f.message,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: ProjectMembersStatus.failure,
        errorMessage: Failure.fromException(e).message,
      ));
    }
  }

  Future<void> _onSearchRequested(
    UserSearchRequested event,
    Emitter<ProjectMembersState> emit,
  ) async {
    emit(state.copyWith(isSearching: true, clearError: true));
    try {
      final results = await _findAvailableUsers(state.project, event.query);
      emit(state.copyWith(searchResults: results, isSearching: false));
    } on Failure catch (f) {
      emit(state.copyWith(isSearching: false, errorMessage: f.message));
    } catch (e) {
      emit(state.copyWith(
        isSearching: false,
        errorMessage: Failure.fromException(e).message,
      ));
    }
  }

  Future<void> _onMemberAdded(
    MemberAdded event,
    Emitter<ProjectMembersState> emit,
  ) async {
    emit(state.copyWith(
      status: ProjectMembersStatus.submitting,
      clearError: true,
      clearActionMessage: true,
    ));
    try {
      final updated = await _projectsRepository.addMember(
        event.projectId,
        AddProjectMemberRequest(userId: event.userId),
      );
      if (_activityRepository != null &&
          event.actorUserId != null &&
          event.actorUserId!.isNotEmpty) {
        try {
          await _activityRepository.logActivity(
            CreateActivityRequest(
              user: event.actorUserId!,
              project: event.projectId,
              action: ActivityAction.memberAdded,
              entityType: ActivityEntityType.member,
              description: 'Added a member to project "${updated.name}"',
            ),
          );
        } catch (_) {}
      }
      final available = await _findAvailableUsers(updated, '');
      emit(state.copyWith(
        status: ProjectMembersStatus.loaded,
        project: updated,
        searchResults: available,
        actionMessage: 'Member added to project.',
      ));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: ProjectMembersStatus.loaded,
        errorMessage: f.message,
      ));
    }
  }

  Future<void> _onMemberRemoved(
    MemberRemoved event,
    Emitter<ProjectMembersState> emit,
  ) async {
    if (state.project?.isOwner(event.userId) == true) {
      emit(state.copyWith(
        errorMessage: 'Project owner cannot be removed.',
      ));
      return;
    }
    emit(state.copyWith(
      status: ProjectMembersStatus.submitting,
      clearError: true,
      clearActionMessage: true,
    ));
    try {
      final updated = await _projectsRepository.removeMember(
        event.projectId,
        event.userId,
      );
      if (_activityRepository != null &&
          event.actorUserId != null &&
          event.actorUserId!.isNotEmpty) {
        try {
          await _activityRepository.logActivity(
            CreateActivityRequest(
              user: event.actorUserId!,
              project: event.projectId,
              action: ActivityAction.memberRemoved,
              entityType: ActivityEntityType.member,
              description: 'Removed a member from project "${updated.name}"',
            ),
          );
        } catch (_) {}
      }
      final available = await _findAvailableUsers(updated, '');
      emit(state.copyWith(
        status: ProjectMembersStatus.loaded,
        project: updated,
        searchResults: available,
        actionMessage: 'Member removed from project.',
      ));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: ProjectMembersStatus.loaded,
        errorMessage: f.message,
      ));
    }
  }
}
