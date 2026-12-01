import 'package:taskflow_mobile/core/constants/api_endpoints.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/health_status_model.dart';
import 'package:taskflow_mobile/core/models/json_helpers.dart';
import 'package:taskflow_mobile/core/network/dio_client.dart';

abstract class HealthRepository {
  Future<HealthStatusModel> checkHealth();
  Future<HealthStatusModel> checkWelcome();
}

class HealthRepositoryImpl implements HealthRepository {
  HealthRepositoryImpl({required DioClient dioClient})
      : _dioClient = dioClient;

  final DioClient _dioClient;

  @override
  Future<HealthStatusModel> checkHealth() async {
    try {
      final response = await _dioClient.get(ApiEndpoints.health);
      return HealthStatusModel.fromJson(safeMap(response.data));
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<HealthStatusModel> checkWelcome() async {
    try {
      final response = await _dioClient.get(ApiEndpoints.rootWelcome);
      return HealthStatusModel.fromJson(safeMap(response.data));
    } catch (e) {
      throw Failure.fromException(e);
    }
  }
}
