import 'dart:async';

import 'package:dio/dio.dart';
import 'package:taskflow_mobile/core/constants/api_endpoints.dart';
import 'package:taskflow_mobile/core/storage/token_storage.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required TokenStorage tokenStorage,
    FutureOr<void> Function()? onUnauthorized,
  })  : _tokenStorage = tokenStorage,
        _onUnauthorized = onUnauthorized;

  final TokenStorage _tokenStorage;
  FutureOr<void> Function()? _onUnauthorized;

  set onUnauthorized(FutureOr<void> Function()? callback) {
    _onUnauthorized = callback;
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final path = options.path;
    final isPublic = ApiEndpoints.publicEndpoints.any(
      (endpoint) => path == endpoint || path.endsWith(endpoint),
    );
    if (!isPublic) {
      final token = await _tokenStorage.readToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode == 401) {
      final path = err.requestOptions.path;
      final skipRedirect = err.requestOptions.extra['skipAuthRedirect'] == true;
      final isPublic = ApiEndpoints.publicEndpoints.any(
        (endpoint) => path == endpoint || path.endsWith(endpoint),
      );
      if (!isPublic && !skipRedirect) {
        await _tokenStorage.clearToken();
        await _onUnauthorized?.call();
      }
    }
    handler.next(err);
  }
}
