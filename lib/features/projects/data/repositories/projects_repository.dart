import 'package:taskflow_mobile/core/constants/api_endpoints.dart';
import 'package:taskflow_mobile/core/constants/app_constants.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/core/network/dio_client.dart';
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
  Future<ProjectModel> addMember(
    String projectId,
    AddProjectMemberRequest request,
  );
  Future<ProjectModel> updateMemberRole(
    String projectId,
    String userId,
    ProjectMemberRole role,
  );
  Future<void> removeMember(String projectId, String userId);
}

class ProjectsRepositoryImpl implements ProjectsRepository {
  ProjectsRepositoryImpl({required DioClient dioClient})
      : _dioClient = dioClient;

  final DioClient _dioClient;

  @override
  Future<PaginatedResponse<ProjectModel>> getProjects({
    int page = AppConstants.defaultPage,
    int limit = AppConstants.defaultPageSize,
    String? search,
    ProjectStatus? status,
    String? sort,
  }) async {
    try {
      final response = await _dioClient.get(
        ApiEndpoints.projects,
        queryParameters: {
          'page': page,
          'limit': limit,
          if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
          if (status != null && status != ProjectStatus.unknown)
            'status': status.name,
          if (sort != null && sort.isNotEmpty) 'sort': sort,
        },
      );
      return ApiResponseParser.extractPaginated(
        response.data,
        ProjectModel.fromJson,
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<ProjectModel> getProjectById(String id) async {
    try {
      final response = await _dioClient.get(ApiEndpoints.projectById(id));
      return ApiResponseParser.extractData(
        response.data,
        (data) => ProjectModel.fromJson(Map<String, dynamic>.from(data as Map)),
      );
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
      return ApiResponseParser.extractData(
        response.data,
        (data) => ProjectModel.fromJson(Map<String, dynamic>.from(data as Map)),
      );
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
      return ApiResponseParser.extractData(
        response.data,
        (data) => ProjectModel.fromJson(Map<String, dynamic>.from(data as Map)),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<ProjectModel> archiveProject(String id) async {
    try {
      final response = await _dioClient.patch(ApiEndpoints.archiveProject(id));
      return ApiResponseParser.extractData(
        response.data,
        (data) => ProjectModel.fromJson(Map<String, dynamic>.from(data as Map)),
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
      return ApiResponseParser.extractData(
        response.data,
        (data) => ProjectModel.fromJson(Map<String, dynamic>.from(data as Map)),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<ProjectModel> updateMemberRole(
    String projectId,
    String userId,
    ProjectMemberRole role,
  ) async {
    try {
      final response = await _dioClient.patch(
        ApiEndpoints.projectMember(projectId, userId),
        data: {'role': role.name},
      );
      return ApiResponseParser.extractData(
        response.data,
        (data) => ProjectModel.fromJson(Map<String, dynamic>.from(data as Map)),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<void> removeMember(String projectId, String userId) async {
    try {
      final response = await _dioClient.delete(
        ApiEndpoints.projectMember(projectId, userId),
      );
      if (response.statusCode != 204 && response.data is Map) {
        ApiResponseParser.ensureSuccess(ApiResponseParser.asMap(response.data));
      }
    } catch (e) {
      throw Failure.fromException(e);
    }
  }
}
