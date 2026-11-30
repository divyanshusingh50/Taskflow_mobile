import 'package:taskflow_mobile/core/constants/api_endpoints.dart';
import 'package:taskflow_mobile/core/constants/app_constants.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/core/network/dio_client.dart';
import 'package:taskflow_mobile/features/tasks/data/models/task_model.dart';

abstract class TasksRepository {
  Future<PaginatedResponse<TaskModel>> getTasks({
    int page = AppConstants.defaultPage,
    int limit = AppConstants.defaultPageSize,
    String? projectId,
    TaskStatus? status,
    TaskPriority? priority,
    String? assignedTo,
    DateTime? dueBefore,
    DateTime? dueAfter,
    String? search,
    String? sort,
    List<String>? tags,
  });

  Future<TaskModel> getTaskById(String id);
  Future<TaskModel> createTask(TaskCreateRequest request);
  Future<TaskModel> updateTask(String id, TaskUpdateRequest request);
  Future<TaskModel> updateTaskStatus(String id, TaskStatus status);
  Future<TaskModel> assignTask(String id, String? assignedTo);
  Future<void> archiveTask(String id);
}

class TasksRepositoryImpl implements TasksRepository {
  TasksRepositoryImpl({required DioClient dioClient})
      : _dioClient = dioClient;

  final DioClient _dioClient;

  @override
  Future<PaginatedResponse<TaskModel>> getTasks({
    int page = AppConstants.defaultPage,
    int limit = AppConstants.defaultPageSize,
    String? projectId,
    TaskStatus? status,
    TaskPriority? priority,
    String? assignedTo,
    DateTime? dueBefore,
    DateTime? dueAfter,
    String? search,
    String? sort,
    List<String>? tags,
  }) async {
    try {
      final response = await _dioClient.get(
        ApiEndpoints.tasks,
        queryParameters: {
          'page': page,
          'limit': limit,
          if (projectId != null && projectId.isNotEmpty) 'project': projectId,
          if (status != null && status != TaskStatus.unknown)
            'status': status.apiValue,
          if (priority != null && priority != TaskPriority.unknown)
            'priority': priority.name,
          if (assignedTo != null && assignedTo.isNotEmpty)
            'assignedTo': assignedTo,
          if (dueBefore != null) 'dueBefore': dueBefore.toUtc().toIso8601String(),
          if (dueAfter != null) 'dueAfter': dueAfter.toUtc().toIso8601String(),
          if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
          if (sort != null && sort.isNotEmpty) 'sort': sort,
          if (tags != null && tags.isNotEmpty) 'tags': tags.join(','),
        },
      );
      return ApiResponseParser.extractPaginated(
        response.data,
        TaskModel.fromJson,
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<TaskModel> getTaskById(String id) async {
    try {
      final response = await _dioClient.get(ApiEndpoints.taskById(id));
      return ApiResponseParser.extractData(
        response.data,
        (data) => TaskModel.fromJson(Map<String, dynamic>.from(data as Map)),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<TaskModel> createTask(TaskCreateRequest request) async {
    try {
      final response = await _dioClient.post(
        ApiEndpoints.tasks,
        data: request.toJson(),
      );
      return ApiResponseParser.extractData(
        response.data,
        (data) => TaskModel.fromJson(Map<String, dynamic>.from(data as Map)),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<TaskModel> updateTask(String id, TaskUpdateRequest request) async {
    try {
      final response = await _dioClient.put(
        ApiEndpoints.taskById(id),
        data: request.toJson(),
      );
      return ApiResponseParser.extractData(
        response.data,
        (data) => TaskModel.fromJson(Map<String, dynamic>.from(data as Map)),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<TaskModel> updateTaskStatus(String id, TaskStatus status) async {
    try {
      final response = await _dioClient.patch(
        ApiEndpoints.taskStatus(id),
        data: UpdateTaskStatusRequest(status: status).toJson(),
      );
      return ApiResponseParser.extractData(
        response.data,
        (data) => TaskModel.fromJson(Map<String, dynamic>.from(data as Map)),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<TaskModel> assignTask(String id, String? assignedTo) async {
    try {
      final response = await _dioClient.patch(
        ApiEndpoints.taskAssign(id),
        data: AssignTaskRequest(assignedTo: assignedTo).toJson(),
      );
      return ApiResponseParser.extractData(
        response.data,
        (data) => TaskModel.fromJson(Map<String, dynamic>.from(data as Map)),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<void> archiveTask(String id) async {
    try {
      final response = await _dioClient.delete(ApiEndpoints.taskById(id));
      if (response.statusCode != 204 && response.data is Map) {
        ApiResponseParser.ensureSuccess(ApiResponseParser.asMap(response.data));
      }
    } catch (e) {
      throw Failure.fromException(e);
    }
  }
}
