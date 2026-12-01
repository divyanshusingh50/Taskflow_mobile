import 'package:taskflow_mobile/core/constants/api_endpoints.dart';
import 'package:taskflow_mobile/core/constants/app_constants.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/models/json_helpers.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/core/network/dio_client.dart';
import 'package:taskflow_mobile/features/activity/data/models/activity_log_model.dart';

abstract class ActivityRepository {
  Future<PaginatedResponse<ActivityLogModel>> getActivity({
    int page = AppConstants.defaultPage,
    int limit = AppConstants.defaultPageSize,
    String? projectId,
    String? taskId,
    String? userId,
    ActivityAction? action,
    ActivityEntityType? entityType,
  });

  Future<ActivityLogModel> logActivity(CreateActivityRequest request);
}

class ActivityRepositoryImpl implements ActivityRepository {
  ActivityRepositoryImpl({required DioClient dioClient})
      : _dioClient = dioClient;

  final DioClient _dioClient;

  @override
  Future<PaginatedResponse<ActivityLogModel>> getActivity({
    int page = AppConstants.defaultPage,
    int limit = AppConstants.defaultPageSize,
    String? projectId,
    String? taskId,
    String? userId,
    ActivityAction? action,
    ActivityEntityType? entityType,
  }) async {
    try {
      final hasExtraFilters = userId != null ||
          (action != null && action != ActivityAction.unknown) ||
          (entityType != null && entityType != ActivityEntityType.unknown);

      final String path;
      final Map<String, dynamic> query;

      if (!hasExtraFilters && taskId != null && taskId.isNotEmpty) {
        path = ApiEndpoints.taskActivity(taskId);
        query = {'page': page, 'limit': limit};
      } else if (!hasExtraFilters &&
          projectId != null &&
          projectId.isNotEmpty) {
        path = ApiEndpoints.projectActivity(projectId);
        query = {'page': page, 'limit': limit};
      } else {
        path = ApiEndpoints.activity;
        query = {
          'page': page,
          'limit': limit,
          if (userId != null && userId.isNotEmpty) 'userId': userId,
          if (projectId != null && projectId.isNotEmpty) 'projectId': projectId,
          if (taskId != null && taskId.isNotEmpty) 'taskId': taskId,
          if (action != null && action != ActivityAction.unknown)
            'action': action.apiValue,
          if (entityType != null && entityType != ActivityEntityType.unknown)
            'entityType': entityType.name,
        };
      }

      final response = await _dioClient.get(path, queryParameters: query);
      return ApiResponseParser.extractPaginated(
        response.data,
        ActivityLogModel.fromJson,
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<ActivityLogModel> logActivity(CreateActivityRequest request) async {
    try {
      final response = await _dioClient.post(
        ApiEndpoints.activity,
        data: request.toJson(),
      );
      return ApiResponseParser.extractData(
        response.data,
        (data) => ActivityLogModel.fromJson(safeMap(data)),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }
}
