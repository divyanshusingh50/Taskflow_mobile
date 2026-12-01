import 'package:taskflow_mobile/core/constants/api_endpoints.dart';
import 'package:taskflow_mobile/core/errors/api_exception.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/models/json_helpers.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/core/network/dio_client.dart';
import 'package:taskflow_mobile/features/activity/data/models/activity_log_model.dart';
import 'package:taskflow_mobile/features/activity/data/repositories/activity_repository.dart';
import 'package:taskflow_mobile/features/dashboard/data/models/dashboard_models.dart';
import 'package:taskflow_mobile/features/projects/data/repositories/projects_repository.dart';
import 'package:taskflow_mobile/features/tasks/data/repositories/tasks_repository.dart';

abstract class DashboardRepository {
  Future<DashboardSummaryModel> getSummary({String? projectId});
  Future<List<TaskTrendPointModel>> getTrends({
    String period = 'week',
    String? projectId,
  });
}

class DashboardRepositoryImpl implements DashboardRepository {
  DashboardRepositoryImpl({
    required DioClient dioClient,
    required ProjectsRepository projectsRepository,
    required TasksRepository tasksRepository,
    required ActivityRepository activityRepository,
  })  : _dioClient = dioClient,
        _projectsRepository = projectsRepository,
        _tasksRepository = tasksRepository,
        _activityRepository = activityRepository;

  final DioClient _dioClient;
  final ProjectsRepository _projectsRepository;
  final TasksRepository _tasksRepository;
  final ActivityRepository _activityRepository;

  @override
  Future<DashboardSummaryModel> getSummary({String? projectId}) async {
    try {
      final response = await _dioClient.get(
        ApiEndpoints.dashboardSummary,
        queryParameters: {
          if (projectId != null && projectId.isNotEmpty) 'project': projectId,
        },
      );
      return ApiResponseParser.extractData(
        response.data,
        (data) => DashboardSummaryModel.fromJson(safeMap(data)),
      );
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        return _buildFallbackSummary(projectId: projectId);
      }
      throw Failure.fromException(e);
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  Future<DashboardSummaryModel> _buildFallbackSummary({
    String? projectId,
  }) async {
    final projectsPage = await _projectsRepository.getProjects(limit: 50);
    final tasksPage = await _tasksRepository.getTasks(
      projectId: projectId,
      limit: 100,
    );
    List<ActivityLogModel> activities = const [];
    try {
      final actPage = await _activityRepository.getActivity(
        projectId: projectId,
        limit: 5,
      );
      activities = actPage.items;
    } catch (_) {}

    final tasks = tasksPage.items;
    final total = tasks.length;
    final todo = tasks.where((t) => t.status == TaskStatus.todo).length;
    final inProg =
        tasks.where((t) => t.status == TaskStatus.inProgress).length;
    final completed =
        tasks.where((t) => t.status == TaskStatus.completed).length;
    final overdue = tasks.where((t) => t.isOverdue).length;
    final rate = total > 0 ? (completed / total) * 100.0 : 0.0;

    final low = tasks.where((t) => t.priority == TaskPriority.low).length;
    final med = tasks.where((t) => t.priority == TaskPriority.medium).length;
    final high = tasks.where((t) => t.priority == TaskPriority.high).length;

    return DashboardSummaryModel(
      totalTasks: total,
      todoTasks: todo,
      inProgressTasks: inProg,
      completedTasks: completed,
      overdueTasks: overdue,
      completionRate: rate,
      statusDistribution: [
        TaskDistributionModel(label: 'To do', count: todo),
        TaskDistributionModel(label: 'In progress', count: inProg),
        TaskDistributionModel(label: 'Completed', count: completed),
      ],
      priorityDistribution: [
        TaskDistributionModel(label: 'Low', count: low),
        TaskDistributionModel(label: 'Medium', count: med),
        TaskDistributionModel(label: 'High', count: high),
      ],
      recentProjects: projectsPage.items.take(5).toList(),
      upcomingTasks: tasks
          .where((t) => t.status != TaskStatus.completed)
          .take(5)
          .toList(),
      recentActivities: activities,
    );
  }

  @override
  Future<List<TaskTrendPointModel>> getTrends({
    String period = 'week',
    String? projectId,
  }) async {
    try {
      final response = await _dioClient.get(
        ApiEndpoints.dashboardTrends,
        queryParameters: {
          'period': period,
          if (projectId != null && projectId.isNotEmpty) 'project': projectId,
        },
      );
      return ApiResponseParser.extractData(
        response.data,
        (data) => (data as List)
            .whereType<Map>()
            .map((e) => TaskTrendPointModel.fromJson(safeMap(e)))
            .toList(),
      );
    } on ApiException catch (e) {
      if (e.statusCode == 404) return const [];
      throw Failure.fromException(e);
    } catch (e) {
      throw Failure.fromException(e);
    }
  }
}
