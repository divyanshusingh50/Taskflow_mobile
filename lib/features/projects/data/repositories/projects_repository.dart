import 'package:taskflow_mobile/core/constants/api_endpoints.dart';
import 'package:taskflow_mobile/core/constants/app_constants.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/models/json_helpers.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/core/network/dio_client.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';
import 'package:taskflow_mobile/features/profile/data/repositories/profile_repository.dart';
import 'package:taskflow_mobile/features/projects/data/models/project_model.dart';

abstract class ProjectsRepository {
  Future<PaginatedResponse<ProjectModel>> getProjects({
    int page = AppConstants.defaultPage,
    int limit = AppConstants.defaultPageSize,
    String? search,
    ProjectStatus? status,
    String? sort,
  });

  Future<ProjectModel> getProjectById(String id);
  Future<ProjectModel> createProject(ProjectCreateRequest request);
  Future<ProjectModel> updateProject(String id, ProjectUpdateRequest request);
  Future<ProjectModel> archiveProject(String id);
  Future<ProjectModel> deleteProject(String id);
  Future<ProjectModel> addMember(
    String projectId,
    AddProjectMemberRequest request,
  );
  Future<ProjectModel> removeMember(String projectId, String userId);
}

class ProjectsRepositoryImpl implements ProjectsRepository {
  ProjectsRepositoryImpl({
    required DioClient dioClient,
    required ProfileRepository profileRepository,
  })  : _dioClient = dioClient,
        _profileRepository = profileRepository;

  final DioClient _dioClient;
  final ProfileRepository _profileRepository;

  Future<Map<String, UserSummaryModel>> _loadUserMap() async {
    try {
      final users = await _profileRepository.getAllUsers();
      return {for (final u in users) u.id: u.toSummary()};
    } catch (_) {
      return const {};
    }
  }

  ProjectModel _enrichProject(
    ProjectModel project,
    Map<String, UserSummaryModel> userMap,
  ) {
    if (userMap.isEmpty) return project;
    final resolvedOwner = userMap[project.owner.id] ?? project.owner;
    final resolvedMembers = project.members.map((m) {
      final resolvedUser = userMap[m.user.id];
      if (resolvedUser == null) return m;
      return ProjectMemberModel(
        user: resolvedUser,
        role: m.role,
        joinedAt: m.joinedAt,
      );
    }).toList();

    return project.copyWith(
      owner: resolvedOwner,
      members: resolvedMembers,
    );
  }

  @override
  Future<PaginatedResponse<ProjectModel>> getProjects({
    int page = AppConstants.defaultPage,
    int limit = AppConstants.defaultPageSize,
    String? search,
    ProjectStatus? status,
    String? sort,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        if (status != null && status != ProjectStatus.unknown)
          'status': status.name,
        if (search != null && search.trim().isNotEmpty)
          'search': search.trim(),
      };
      final response = await _dioClient.get(
        ApiEndpoints.projects,
        queryParameters: queryParams.isEmpty ? null : queryParams,
      );
      final parsed = ApiResponseParser.extractPaginated(
        response.data,
        ProjectModel.fromJson,
      );
      final userMap = await _loadUserMap();
      var items = parsed.items.map((p) => _enrichProject(p, userMap)).toList();

      if (status != null && status != ProjectStatus.unknown) {
        items = items.where((p) => p.status == status).toList();
      }
      if (search != null && search.trim().isNotEmpty) {
        final q = search.trim().toLowerCase();
        items = items
            .where(
              (p) =>
                  p.name.toLowerCase().contains(q) ||
                  (p.description?.toLowerCase().contains(q) ?? false),
            )
            .toList();
      }

      return PaginatedResponse(
        items: items,
        meta: PaginationMeta(
          page: 1,
          limit: items.isEmpty ? limit : items.length,
          total: items.length,
          totalPages: items.isEmpty ? 0 : 1,
        ),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<ProjectModel> getProjectById(String id) async {
    try {
      final response = await _dioClient.get(ApiEndpoints.projectById(id));
      final project = ApiResponseParser.extractData(
        response.data,
        (data) => ProjectModel.fromJson(safeMap(data)),
      );
      final userMap = await _loadUserMap();
      return _enrichProject(project, userMap);
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<ProjectModel> createProject(ProjectCreateRequest request) async {
    try {
      final response = await _dioClient.post(
        ApiEndpoints.projects,
        data: request.toJson(),
      );
      final project = ApiResponseParser.extractData(
        response.data,
        (data) => ProjectModel.fromJson(safeMap(data)),
      );
      final userMap = await _loadUserMap();
      return _enrichProject(project, userMap);
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<ProjectModel> updateProject(
    String id,
    ProjectUpdateRequest request,
  ) async {
    try {
      final response = await _dioClient.put(
        ApiEndpoints.projectById(id),
        data: request.toJson(),
      );
      final project = ApiResponseParser.extractData(
        response.data,
        (data) => ProjectModel.fromJson(safeMap(data)),
      );
      final userMap = await _loadUserMap();
      return _enrichProject(project, userMap);
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<ProjectModel> archiveProject(String id) {
    return updateProject(
      id,
      const ProjectUpdateRequest(status: ProjectStatus.archived),
    );
  }

  @override
  Future<ProjectModel> deleteProject(String id) async {
    try {
      final response = await _dioClient.delete(ApiEndpoints.projectById(id));
      return ApiResponseParser.extractData(
        response.data,
        (data) => ProjectModel.fromJson(safeMap(data)),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<ProjectModel> addMember(
    String projectId,
    AddProjectMemberRequest request,
  ) async {
    try {
      final response = await _dioClient.post(
        ApiEndpoints.projectMembers(projectId),
        data: request.toJson(),
      );
      final project = ApiResponseParser.extractData(
        response.data,
        (data) => ProjectModel.fromJson(safeMap(data)),
      );
      final userMap = await _loadUserMap();
      return _enrichProject(project, userMap);
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<ProjectModel> removeMember(String projectId, String userId) async {
    try {
      final response = await _dioClient.delete(
        ApiEndpoints.projectMember(projectId, userId),
      );
      final project = ApiResponseParser.extractData(
        response.data,
        (data) => ProjectModel.fromJson(safeMap(data)),
      );
      final userMap = await _loadUserMap();
      return _enrichProject(project, userMap);
    } catch (e) {
      throw Failure.fromException(e);
    }
  }
}
