import 'package:equatable/equatable.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';
import 'package:taskflow_mobile/features/organisations/data/models/organisation_model.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class AppStarted extends AuthEvent {
  const AppStarted();
}

class LoginSubmitted extends AuthEvent {
  const LoginSubmitted({
    required this.email,
    required this.password,
  });

  final String email;
  final String password;

  @override
  List<Object?> get props => [email, password];
}

class RegistrationSubmitted extends AuthEvent {
  const RegistrationSubmitted({
    required this.name,
    required this.email,
    required this.password,
    required this.organisationId,
    this.role = UserRole.user,
  });

  final String name;
  final String email;
  final String password;
  final String organisationId;
  final UserRole role;

  @override
  List<Object?> get props => [name, email, password, organisationId, role];
}

class OrganisationRegistrationSubmitted extends AuthEvent {
  const OrganisationRegistrationSubmitted(this.request);

  final OrganisationRegisterRequest request;

  @override
  List<Object?> get props => [request];
}

class SessionUserUpdated extends AuthEvent {
  const SessionUserUpdated(this.user);

  final UserModel user;

  @override
  List<Object?> get props => [user];
}

class SessionExpired extends AuthEvent {
  const SessionExpired();
}

class LogoutRequested extends AuthEvent {
  const LogoutRequested();
}
