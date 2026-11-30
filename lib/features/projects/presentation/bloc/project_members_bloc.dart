import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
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
    required this.role,
  });

  final String projectId;
  final String userId;
  final ProjectMemberRole role;

  @override
  List<Object?> get props => [projectId, userId, role];
}

class MemberRoleChanged extends ProjectMembersEvent {
  const MemberRoleChanged({
    required this.projectId,
    required this.userId,
    required this.role,
  });

  final String projectId;
  final String userId;
  final ProjectMemberRole role;

  @override
  List<Object?> get props => [projectId, userId, role];
}

class MemberRemoved extends ProjectMembersEvent {
  const MemberRemoved({
    required this.projectId,
    required this.userId,
  });

  final String projectId;
  final String userId;

  @override
  List<Object?> get props => [projectId, userId];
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
  })  : _projectsRepository = projectsRepository,
        _profileRepository = profileRepository,
        super(const ProjectMembersState()) {
    on<ProjectMembersRequested>(_onRequested);
    on<UserSearchRequested>(_onSearchRequested);
    on<MemberAdded>(_onMemberAdded);
    on<MemberRoleChanged>(_onRoleChanged);
    on<MemberRemoved>(_onMemberRemoved);
  }

  final ProjectsRepository _projectsRepository;
  final ProfileRepository _profileRepository;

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
      emit(state.copyWith(
        status: ProjectMembersStatus.loaded,
        project: project,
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
    if (event.query.trim().length < 2) {
      emit(state.copyWith(searchResults: const [], isSearching: false));
      return;
    }
    emit(state.copyWith(isSearching: true, clearError: true));
    try {
      final results = await _profileRepository.searchUsers(
        query: event.query,
        projectId: event.projectId,
      );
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
        AddProjectMemberRequest(userId: event.userId, role: event.role),
      );
      emit(state.copyWith(
        status: ProjectMembersStatus.loaded,
        project: updated,
        searchResults: const [],
        actionMessage: 'Member added to project.',
      ));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: ProjectMembersStatus.loaded,
        errorMessage: f.message,
      ));
    }
  }

  Future<void> _onRoleChanged(
    MemberRoleChanged event,
    Emitter<ProjectMembersState> emit,
  ) async {
    emit(state.copyWith(
      status: ProjectMembersStatus.submitting,
      clearError: true,
      clearActionMessage: true,
    ));
    try {
      final updated = await _projectsRepository.updateMemberRole(
        event.projectId,
        event.userId,
        event.role,
      );
      emit(state.copyWith(
        status: ProjectMembersStatus.loaded,
        project: updated,
        actionMessage: 'Member role updated.',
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
      await _projectsRepository.removeMember(event.projectId, event.userId);
      final refreshed =
          await _projectsRepository.getProjectById(event.projectId);
      emit(state.copyWith(
        status: ProjectMembersStatus.loaded,
        project: refreshed,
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
