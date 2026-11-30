import 'package:taskflow_mobile/core/constants/api_endpoints.dart';
import 'package:taskflow_mobile/core/constants/app_constants.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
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
  });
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
  }) async {
    try {
      final response = await _dioClient.get(
        ApiEndpoints.activity,
        queryParameters: {
          'page': page,
          'limit': limit,
          if (projectId != null && projectId.isNotEmpty) 'project': projectId,
          if (taskId != null && taskId.isNotEmpty) 'task': taskId,
          if (userId != null && userId.isNotEmpty) 'user': userId,
          if (action != null && action != ActivityAction.unknown)
            'action': action.name,
        },
      );
      return ApiResponseParser.extractPaginated(
        response.data,
        ActivityLogModel.fromJson,
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }
}
