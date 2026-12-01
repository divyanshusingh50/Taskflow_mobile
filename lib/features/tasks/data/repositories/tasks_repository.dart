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
import 'package:taskflow_mobile/features/projects/data/repositories/projects_repository.dart';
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
  TasksRepositoryImpl({
    required DioClient dioClient,
    required ProjectsRepository projectsRepository,
    required ProfileRepository profileRepository,
  })  : _dioClient = dioClient,
        _projectsRepository = projectsRepository,
        _profileRepository = profileRepository;

  final DioClient _dioClient;
  final ProjectsRepository _projectsRepository;
  final ProfileRepository _profileRepository;

  Future<(Map<String, ProjectSummaryModel>, Map<String, UserSummaryModel>)>
      _loadRefMaps() async {
    var projectMap = <String, ProjectSummaryModel>{};
    var userMap = <String, UserSummaryModel>{};
    try {
      final projects = await _projectsRepository.getProjects(limit: 100);
      projectMap = {for (final p in projects.items) p.id: p.toSummary()};
    } catch (_) {}
    try {
      final users = await _profileRepository.getAllUsers();
      userMap = {for (final u in users) u.id: u.toSummary()};
    } catch (_) {}
    return (projectMap, userMap);
  }

  TaskModel _enrichTask(
    TaskModel task,
    Map<String, ProjectSummaryModel> projectMap,
    Map<String, UserSummaryModel> userMap,
  ) {
    final resolvedProject = projectMap[task.project.id] ?? task.project;
    final resolvedCreator = userMap[task.createdBy.id] ?? task.createdBy;
    final resolvedAssignee = task.assignedTo != null
        ? (userMap[task.assignedTo!.id] ?? task.assignedTo)
        : null;
    return task.copyWith(
      project: resolvedProject,
      createdBy: resolvedCreator,
      assignedTo: resolvedAssignee,
    );
  }

  int _priorityRank(TaskPriority p) {
    return switch (p) {
      TaskPriority.high => 3,
      TaskPriority.medium => 2,
      TaskPriority.low => 1,
      TaskPriority.unknown => 0,
    };
  }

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
      final queryParams = <String, dynamic>{
        if (projectId != null && projectId.isNotEmpty) 'project': projectId,
        if (status != null && status != TaskStatus.unknown)
          'status': status.apiValue,
        if (priority != null && priority != TaskPriority.unknown)
          'priority': priority.name,
        if (assignedTo != null && assignedTo.isNotEmpty)
          'assignedTo': assignedTo,
        'isArchived': false,
      };
      final response = await _dioClient.get(
        ApiEndpoints.tasks,
        queryParameters: queryParams,
      );
      final parsed = ApiResponseParser.extractPaginated(
        response.data,
        TaskModel.fromJson,
      );
      final (projectMap, userMap) = await _loadRefMaps();
      var items = parsed.items
          .where((t) => !t.isArchived)
          .map((t) => _enrichTask(t, projectMap, userMap))
          .toList();

      if (projectId != null && projectId.isNotEmpty) {
        items = items.where((t) => t.project.id == projectId).toList();
      }
      if (status != null && status != TaskStatus.unknown) {
        items = items.where((t) => t.status == status).toList();
      }
      if (priority != null && priority != TaskPriority.unknown) {
        items = items.where((t) => t.priority == priority).toList();
      }
      if (assignedTo != null && assignedTo.isNotEmpty) {
        items = items.where((t) => t.assignedTo?.id == assignedTo).toList();
      }
      if (dueAfter != null) {
        items = items
            .where((t) => t.dueDate != null && !t.dueDate!.isBefore(dueAfter))
            .toList();
      }
      if (dueBefore != null) {
        items = items
            .where((t) => t.dueDate != null && !t.dueDate!.isAfter(dueBefore))
            .toList();
      }
      if (search != null && search.trim().isNotEmpty) {
        final q = search.trim().toLowerCase();
        items = items
            .where(
              (t) =>
                  t.title.toLowerCase().contains(q) ||
                  (t.description?.toLowerCase().contains(q) ?? false),
            )
            .toList();
      }
      if (tags != null && tags.isNotEmpty) {
        final wanted = tags.map((e) => e.toLowerCase()).toSet();
        items = items
            .where(
              (t) => t.tags.any((tag) => wanted.contains(tag.toLowerCase())),
            )
            .toList();
      }

      switch (sort) {
        case 'oldest':
          items.sort((a, b) => a.createdAt.compareTo(b.createdAt));
          break;
        case 'dueDate':
          items.sort((a, b) {
            if (a.dueDate == null && b.dueDate == null) return 0;
            if (a.dueDate == null) return 1;
            if (b.dueDate == null) return -1;
            return a.dueDate!.compareTo(b.dueDate!);
          });
          break;
        case 'priority':
          items.sort(
            (a, b) => _priorityRank(b.priority).compareTo(_priorityRank(a.priority)),
          );
          break;
        case 'newest':
        default:
          items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          break;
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
  Future<TaskModel> getTaskById(String id) async {
    try {
      final response = await _dioClient.get(ApiEndpoints.taskById(id));
      final task = ApiResponseParser.extractData(
        response.data,
        (data) => TaskModel.fromJson(safeMap(data)),
      );
      final (projectMap, userMap) = await _loadRefMaps();
      return _enrichTask(task, projectMap, userMap);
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
      final task = ApiResponseParser.extractData(
        response.data,
        (data) => TaskModel.fromJson(safeMap(data)),
      );
      final (projectMap, userMap) = await _loadRefMaps();
      return _enrichTask(task, projectMap, userMap);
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
      final task = ApiResponseParser.extractData(
        response.data,
        (data) => TaskModel.fromJson(safeMap(data)),
      );
      final (projectMap, userMap) = await _loadRefMaps();
      return _enrichTask(task, projectMap, userMap);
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
      final task = ApiResponseParser.extractData(
        response.data,
        (data) => TaskModel.fromJson(safeMap(data)),
      );
      final (projectMap, userMap) = await _loadRefMaps();
      return _enrichTask(task, projectMap, userMap);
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
      final task = ApiResponseParser.extractData(
        response.data,
        (data) => TaskModel.fromJson(safeMap(data)),
      );
      final (projectMap, userMap) = await _loadRefMaps();
      return _enrichTask(task, projectMap, userMap);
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
