import 'package:equatable/equatable.dart';

class FieldValidationError extends Equatable {
  const FieldValidationError({
    required this.field,
    required this.message,
  });

  final String field;
  final String message;

  factory FieldValidationError.fromJson(Map<String, dynamic> json) {
    return FieldValidationError(
      field: (json['field'] ?? '').toString(),
      message: (json['message'] ?? 'Invalid value').toString(),
    );
  }

  @override
  List<Object?> get props => [field, message];
}

class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.errors = const [],
    this.isNetworkError = false,
    this.isTimeout = false,
  });

  final String message;
  final int? statusCode;
  final List<FieldValidationError> errors;
  final bool isNetworkError;
  final bool isTimeout;

  String? fieldError(String field) {
    for (final err in errors) {
      if (err.field.toLowerCase() == field.toLowerCase()) {
        return err.message;
      }
    }
    return null;
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}
