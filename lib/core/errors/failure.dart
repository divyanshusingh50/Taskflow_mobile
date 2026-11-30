import 'package:equatable/equatable.dart';
import 'package:taskflow_mobile/core/errors/api_exception.dart';

abstract class Failure extends Equatable {
  const Failure(
    this.message, {
    this.statusCode,
    this.fieldErrors = const [],
  });

  final String message;
  final int? statusCode;
  final List<FieldValidationError> fieldErrors;

  String? errorForField(String field) {
    for (final error in fieldErrors) {
      if (error.field.toLowerCase() == field.toLowerCase()) {
        return error.message;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => [message, statusCode, fieldErrors];

  static Failure fromException(Object error) {
    if (error is Failure) return error;
    if (error is ApiException) {
      if (error.isNetworkError || error.isTimeout) {
        return NetworkFailure(error.message);
      }
      switch (error.statusCode) {
        case 400:
        case 422:
          return ValidationFailure(
            error.message,
            statusCode: error.statusCode,
            fieldErrors: error.errors,
          );
        case 401:
          return UnauthorizedFailure(error.message);
        case 403:
          return ForbiddenFailure(error.message);
        case 404:
          return NotFoundFailure(error.message);
        case 409:
          return ConflictFailure(error.message, fieldErrors: error.errors);
        case 429:
          return RateLimitFailure(error.message);
        default:
          if (error.statusCode != null && error.statusCode! >= 500) {
            return ServerFailure(error.message, error.statusCode);
          }
          return UnknownFailure(error.message, error.statusCode);
      }
    }
    return UnknownFailure(error.toString());
  }
}

class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message = 'Unable to connect. Please check your network connection.',
  ]);
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([
    super.message = 'Your session has expired. Please sign in again.',
  ]) : super(statusCode: 401);
}

class ForbiddenFailure extends Failure {
  const ForbiddenFailure([
    super.message = 'You do not have permission to perform this action.',
  ]) : super(statusCode: 403);
}

class NotFoundFailure extends Failure {
  const NotFoundFailure([
    super.message = 'The requested resource was not found.',
  ]) : super(statusCode: 404);
}

class ConflictFailure extends Failure {
  const ConflictFailure(
    super.message, {
    super.fieldErrors,
  }) : super(statusCode: 409);
}

class ValidationFailure extends Failure {
  const ValidationFailure(
    super.message, {
    super.statusCode = 400,
    super.fieldErrors,
  });
}

class RateLimitFailure extends Failure {
  const RateLimitFailure([
    super.message = 'Too many requests. Please try again shortly.',
  ]) : super(statusCode: 429);
}

class ServerFailure extends Failure {
  const ServerFailure([
    super.message = 'Server error occurred. Please try again later.',
    int? statusCode = 500,
  ]) : super(statusCode: statusCode);
}

class UnknownFailure extends Failure {
  const UnknownFailure([
    super.message = 'Something went wrong. Please try again.',
    int? statusCode,
  ]) : super(statusCode: statusCode);
}
