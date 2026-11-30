import 'package:taskflow_mobile/core/constants/api_endpoints.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/core/network/dio_client.dart';
import 'package:taskflow_mobile/features/dashboard/data/models/dashboard_models.dart';

abstract class DashboardRepository {
  Future<DashboardSummaryModel> getSummary({String? projectId});
  Future<List<TaskTrendPointModel>> getTrends({
    String period = 'week',
    String? projectId,
  });
}

class DashboardRepositoryImpl implements DashboardRepository {
  DashboardRepositoryImpl({required DioClient dioClient})
      : _dioClient = dioClient;

  final DioClient _dioClient;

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
        (data) => DashboardSummaryModel.fromJson(
          Map<String, dynamic>.from(data as Map),
        ),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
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
            .map(
              (e) => TaskTrendPointModel.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList(),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }
}
