import 'package:taskflow_mobile/core/constants/api_endpoints.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/core/network/dio_client.dart';
import 'package:taskflow_mobile/core/storage/token_storage.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';

abstract class AuthRepository {
  Future<bool> hasToken();
  Future<AuthResponseModel> login(LoginRequestModel request);
  Future<AuthResponseModel?> register(RegisterRequestModel request);
  Future<UserModel> getCurrentUser();
  Future<void> logout();
  Future<void> forgotPassword(String email);
}

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required DioClient dioClient,
    required TokenStorage tokenStorage,
  })  : _dioClient = dioClient,
        _tokenStorage = tokenStorage;

  final DioClient _dioClient;
  final TokenStorage _tokenStorage;

  @override
  Future<bool> hasToken() async {
    final token = await _tokenStorage.readToken();
    return token != null && token.isNotEmpty;
  }

  @override
  Future<AuthResponseModel> login(LoginRequestModel request) async {
    try {
      final response = await _dioClient.post(
        ApiEndpoints.login,
        data: request.toJson(),
      );
      final auth = ApiResponseParser.extractData(
        response.data,
        (data) => AuthResponseModel.fromJson(Map<String, dynamic>.from(data as Map)),
      );
      await _tokenStorage.saveToken(auth.accessToken);
      return auth;
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<AuthResponseModel?> register(RegisterRequestModel request) async {
    try {
      final response = await _dioClient.post(
        ApiEndpoints.register,
        data: request.toJson(),
      );
      final map = ApiResponseParser.asMap(response.data);
      ApiResponseParser.ensureSuccess(map);
      final payload = map['data'] is Map
          ? Map<String, dynamic>.from(map['data'] as Map)
          : map;
      final token = payload['accessToken'] ?? payload['token'];
      if (token != null && payload['user'] is Map) {
        final auth = AuthResponseModel.fromJson(payload);
        if (auth.accessToken.isNotEmpty) {
          await _tokenStorage.saveToken(auth.accessToken);
        }
        return auth;
      }
      return null;
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<UserModel> getCurrentUser() async {
    try {
      final response = await _dioClient.get(ApiEndpoints.me);
      return ApiResponseParser.extractData(
        response.data,
        (data) {
          final map = Map<String, dynamic>.from(data as Map);
          final userMap = map['user'] is Map
              ? Map<String, dynamic>.from(map['user'] as Map)
              : map;
          return UserModel.fromJson(userMap);
        },
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _dioClient.post(ApiEndpoints.logout);
    } catch (_) {
      // Clear local session even if server logout endpoint is unavailable.
    } finally {
      await _tokenStorage.clearToken();
    }
  }

  @override
  Future<void> forgotPassword(String email) async {
    try {
      final response = await _dioClient.post(
        ApiEndpoints.forgotPassword,
        data: {'email': email.trim().toLowerCase()},
      );
      final map = ApiResponseParser.asMap(response.data);
      ApiResponseParser.ensureSuccess(map);
    } catch (e) {
      throw Failure.fromException(e);
    }
  }
}
