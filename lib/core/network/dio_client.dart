import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:taskflow_mobile/core/constants/api_endpoints.dart';
import 'package:taskflow_mobile/core/constants/app_constants.dart';
import 'package:taskflow_mobile/core/errors/api_exception.dart';
import 'package:taskflow_mobile/core/network/auth_interceptor.dart';

class DioClient {
  DioClient({
    required AuthInterceptor authInterceptor,
    String? baseUrl,
    Dio? dio,
  }) : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl ?? ApiEndpoints.baseUrl,
                connectTimeout: AppConstants.connectTimeout,
                receiveTimeout: AppConstants.receiveTimeout,
                sendTimeout: AppConstants.sendTimeout,
                headers: const {
                  'Content-Type': 'application/json',
                  'Accept': 'application/json',
                },
              ),
            ) {
    _dio.interceptors.add(authInterceptor);
    if (kDebugMode) {
      // Safe request/response metadata logging without tokens or payloads.
      _dio.interceptors.add(
        LogInterceptor(
          requestHeader: false,
          requestBody: false,
          responseHeader: false,
          responseBody: false,
          error: true,
          logPrint: (obj) => debugPrint('[HTTP] $obj'),
        ),
      );
    }
  }

  final Dio _dio;

  Dio get raw => _dio;

  Future<Response<dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return _guard(
      () => _dio.get(
        path,
        queryParameters: _cleanQuery(queryParameters),
        options: options,
      ),
    );
  }

  Future<Response<dynamic>> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    return _guard(
      () => _dio.post(
        path,
        data: data,
        queryParameters: _cleanQuery(queryParameters),
      ),
    );
  }

  Future<Response<dynamic>> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    return _guard(
      () => _dio.put(
        path,
        data: data,
        queryParameters: _cleanQuery(queryParameters),
      ),
    );
  }

  Future<Response<dynamic>> patch(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    return _guard(
      () => _dio.patch(
        path,
        data: data,
        queryParameters: _cleanQuery(queryParameters),
      ),
    );
  }

  Future<Response<dynamic>> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    return _guard(
      () => _dio.delete(
        path,
        data: data,
        queryParameters: _cleanQuery(queryParameters),
      ),
    );
  }

  Map<String, dynamic>? _cleanQuery(Map<String, dynamic>? query) {
    if (query == null) return null;
    final cleaned = <String, dynamic>{};
    query.forEach((key, value) {
      if (value != null) {
        if (value is String && value.trim().isEmpty) return;
        cleaned[key] = value;
      }
    });
    return cleaned;
  }

  Future<Response<dynamic>> _guard(
    Future<Response<dynamic>> Function() request,
  ) async {
    try {
      return await request();
    } on DioException catch (e) {
      throw _mapDioException(e);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(message: e.toString());
    }
  }

  ApiException _mapDioException(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return const ApiException(
        message: 'Request timed out. Please try again.',
        isTimeout: true,
      );
    }
    if (e.type == DioExceptionType.connectionError) {
      return const ApiException(
        message: 'Unable to reach server. Check your connection.',
        isNetworkError: true,
      );
    }
    final response = e.response;
    if (response != null) {
      final statusCode = response.statusCode;
      final data = response.data;
      if (data is Map) {
        final map = Map<String, dynamic>.from(data);
        final rawErrors = map['errors'];
        final fieldErrors = rawErrors is List
            ? rawErrors
                .whereType<Map>()
                .map((item) =>
                    FieldValidationError.fromJson(Map<String, dynamic>.from(item)))
                .toList()
            : const <FieldValidationError>[];
        return ApiException(
          message: (map['message'] ?? _defaultMessageForStatus(statusCode)).toString(),
          statusCode: statusCode,
          errors: fieldErrors,
        );
      }
      return ApiException(
        message: _defaultMessageForStatus(statusCode),
        statusCode: statusCode,
      );
    }
    return const ApiException(
      message: 'Network error occurred. Please try again.',
      isNetworkError: true,
    );
  }

  String _defaultMessageForStatus(int? statusCode) {
    switch (statusCode) {
      case 400:
        return 'Invalid request. Please check your input.';
      case 401:
        return 'Your session has expired. Please sign in again.';
      case 403:
        return 'You do not have permission to perform this action.';
      case 404:
        return 'Requested resource was not found.';
      case 409:
        return 'Conflicting record already exists.';
      case 422:
        return 'Validation failed. Please review the form.';
      case 429:
        return 'Too many requests. Please wait a moment.';
      default:
        if (statusCode != null && statusCode >= 500) {
          return 'Server error occurred. Please try again later.';
        }
        return 'Request failed. Please try again.';
    }
  }
}
