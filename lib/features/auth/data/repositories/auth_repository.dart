import 'package:dio/dio.dart';
import 'package:taskflow_mobile/core/constants/api_endpoints.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/json_helpers.dart';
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
        (data) => AuthResponseModel.fromJson(safeMap(data)),
      );
      if (auth.accessToken.isNotEmpty) {
        await _tokenStorage.saveToken(auth.accessToken);
      }
      return auth;
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  String _extractToken(
    Map<String, dynamic> rootMap,
    Map<String, dynamic> payload,
    Headers headers,
  ) {
    final direct = safeString(
      payload['accessToken'] ??
          payload['token'] ??
          payload['jwt'] ??
          rootMap['accessToken'] ??
          rootMap['token'] ??
          rootMap['jwt'],
    ).trim();
    if (direct.isNotEmpty) return direct;

    final authHeader = headers.value('authorization')?.trim() ?? '';
    if (authHeader.toLowerCase().startsWith('bearer ')) {
      return authHeader.substring(7).trim();
    }
    return headers.value('x-auth-token')?.trim() ?? '';
  }

  @override
  Future<AuthResponseModel?> register(RegisterRequestModel request) async {
    try {
      print('---------${request.toJson()}');
      final response = await _dioClient.post(
        ApiEndpoints.signup,
        data: request.toJson(),
      );
      final map = ApiResponseParser.asMap(response.data);
      ApiResponseParser.ensureSuccess(map);
      final payload = map['data'] is Map ? safeMap(map['data']) : map;
      final token = _extractToken(map, payload, response.headers);

      if (token.isNotEmpty) {
        await _tokenStorage.saveToken(token);
        try {
          final meResponse = await _dioClient.get(
            ApiEndpoints.me,
            options: Options(extra: const {'skipAuthRedirect': true}),
          );
          final verifiedUser = ApiResponseParser.extractData(
            meResponse.data,
            (data) {
              final meMap = safeMap(data);
              final userMap = meMap['user'] is Map ? safeMap(meMap['user']) : meMap;
              return UserModel.fromJson(userMap);
            },
          );
          return AuthResponseModel(accessToken: token, user: verifiedUser);
        } catch (_) {
          // Signup token was rejected by /auth/me; try obtaining a login session.
          await _tokenStorage.clearToken();
        }
      }

      try {
        final loggedIn = await login(
          LoginRequestModel(
            email: request.email,
            password: request.password,
          ),
        );
        if (loggedIn.accessToken.isNotEmpty) {
          return loggedIn;
        }
      } catch (_) {
        await _tokenStorage.clearToken();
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
          final map = safeMap(data);
          final userMap = map['user'] is Map ? safeMap(map['user']) : map;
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
      // Clear local session even if server logout endpoint fails.
    } finally {
      await _tokenStorage.clearToken();
    }
  }

  @override
  Future<void> forgotPassword(String email) async {
    throw const NotFoundFailure(
      'Password reset endpoint is not yet available on the backend.',
    );
  }
}
