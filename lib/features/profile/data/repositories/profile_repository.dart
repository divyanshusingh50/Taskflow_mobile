import 'package:taskflow_mobile/core/constants/api_endpoints.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/core/network/dio_client.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';

abstract class ProfileRepository {
  Future<UserModel> getProfile();
  Future<UserModel> updateProfile({
    required String name,
    String? profileImage,
  });
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
  Future<List<UserSummaryModel>> searchUsers({
    required String query,
    String? projectId,
  });
}

class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl({required DioClient dioClient})
      : _dioClient = dioClient;

  final DioClient _dioClient;

  @override
  Future<UserModel> getProfile() async {
    try {
      final response = await _dioClient.get(ApiEndpoints.userProfile);
      return ApiResponseParser.extractData(
        response.data,
        (data) => UserModel.fromJson(Map<String, dynamic>.from(data as Map)),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<UserModel> updateProfile({
    required String name,
    String? profileImage,
  }) async {
    try {
      final response = await _dioClient.put(
        ApiEndpoints.userProfile,
        data: {
          'name': name.trim(),
          'profileImage': ?profileImage,
        },
      );
      return ApiResponseParser.extractData(
        response.data,
        (data) => UserModel.fromJson(Map<String, dynamic>.from(data as Map)),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final response = await _dioClient.patch(
        ApiEndpoints.changePassword,
        data: {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        },
      );
      final map = ApiResponseParser.asMap(response.data);
      ApiResponseParser.ensureSuccess(map);
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<List<UserSummaryModel>> searchUsers({
    required String query,
    String? projectId,
  }) async {
    try {
      final response = await _dioClient.get(
        ApiEndpoints.searchUsers,
        queryParameters: {
          'query': query.trim(),
          'projectId': ?projectId,
        },
      );
      return ApiResponseParser.extractData(
        response.data,
        (data) => (data as List)
            .whereType<Map>()
            .map((e) => UserSummaryModel.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }
}
