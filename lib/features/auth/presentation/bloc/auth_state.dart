import 'package:equatable/equatable.dart';
import 'package:taskflow_mobile/core/errors/api_exception.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthChecking extends AuthState {
  const AuthChecking();
}

class AuthSubmitting extends AuthState {
  const AuthSubmitting();
}

class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.user);

  final UserModel user;

  @override
  List<Object?> get props => [user];
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated({this.message});

  final String? message;

  @override
  List<Object?> get props => [message];
}

class AuthRegistrationCompleted extends AuthState {
  const AuthRegistrationCompleted(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class AuthFailure extends AuthState {
  const AuthFailure(
    this.message, {
    this.fieldErrors = const [],
  });

  final String message;
  final List<FieldValidationError> fieldErrors;

  @override
  List<Object?> get props => [message, fieldErrors];
}
