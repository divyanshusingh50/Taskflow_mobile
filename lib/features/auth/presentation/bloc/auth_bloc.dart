import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';
import 'package:taskflow_mobile/features/auth/data/repositories/auth_repository.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:taskflow_mobile/features/organisations/data/repositories/organisation_repository.dart';
import 'package:taskflow_mobile/features/profile/data/repositories/profile_repository.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required AuthRepository authRepository,
    OrganisationRepository? organisationRepository,
    ProfileRepository? profileRepository,
  })  : _authRepository = authRepository,
        _organisationRepository = organisationRepository,
        _profileRepository = profileRepository,
        super(const AuthInitial()) {
    on<AppStarted>(_onAppStarted);
    on<LoginSubmitted>(_onLoginSubmitted);
    on<RegistrationSubmitted>(_onRegistrationSubmitted);
    on<OrganisationRegistrationSubmitted>(_onOrganisationRegistrationSubmitted);
    on<SessionUserUpdated>(_onSessionUserUpdated);
    on<SessionExpired>(_onSessionExpired);
    on<LogoutRequested>(_onLogoutRequested);
  }

  final AuthRepository _authRepository;
  final OrganisationRepository? _organisationRepository;
  final ProfileRepository? _profileRepository;

  UserModel? get currentUser {
    final current = state;
    if (current is AuthAuthenticated) return current.user;
    return null;
  }

  Future<void> _onAppStarted(
    AppStarted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthChecking());
    try {
      final hasToken = await _authRepository.hasToken();
      if (!hasToken) {
        emit(const AuthUnauthenticated());
        return;
      }
      final user = await _authRepository.getCurrentUser();
      if (!user.isActive) {
        await _authRepository.logout();
        _profileRepository?.clearCache();
        emit(const AuthUnauthenticated(
          message: 'Your account is inactive. Please contact support.',
        ));
        return;
      }
      _profileRepository?.clearCache();
      emit(AuthAuthenticated(user));
    } catch (_) {
      await _authRepository.logout();
      _profileRepository?.clearCache();
      emit(const AuthUnauthenticated());
    }
  }

  Future<void> _onLoginSubmitted(
    LoginSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthSubmitting());
    try {
      final auth = await _authRepository.login(
        LoginRequestModel(
          email: event.email.trim().toLowerCase(),
          password: event.password,
        ),
      );
      if (!auth.user.isActive) {
        await _authRepository.logout();
        _profileRepository?.clearCache();
        emit(const AuthFailure('Your account is currently inactive.'));
        return;
      }
      _profileRepository?.clearCache();
      emit(AuthAuthenticated(auth.user));
    } on Failure catch (failure) {
      emit(AuthFailure(failure.message, fieldErrors: failure.fieldErrors));
    } catch (e) {
      emit(AuthFailure(Failure.fromException(e).message));
    }
  }

  Future<void> _onRegistrationSubmitted(
    RegistrationSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthSubmitting());
    try {
      final auth = await _authRepository.register(
        RegisterRequestModel(
          name: event.name.trim(),
          email: event.email.trim().toLowerCase(),
          password: event.password,
          organisationId: event.organisationId,
          role: event.role,
        ),
      );
      if (auth != null) {
        _profileRepository?.clearCache();
        emit(AuthAuthenticated(auth.user));
      } else {
        emit(const AuthRegistrationCompleted(
          'Account created successfully. Please sign in.',
        ));
      }
    } on Failure catch (failure) {
      emit(AuthFailure(failure.message, fieldErrors: failure.fieldErrors));
    } catch (e) {
      emit(AuthFailure(Failure.fromException(e).message));
    }
  }

  Future<void> _onOrganisationRegistrationSubmitted(
    OrganisationRegistrationSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    final orgRepo = _organisationRepository;
    if (orgRepo == null) {
      emit(const AuthFailure(
        'Organisation registration service is not configured.',
      ));
      return;
    }
    emit(const AuthSubmitting());
    try {
      final result = await orgRepo.registerOrganisation(event.request);
      _profileRepository?.clearCache();
      if (result.accessToken.isNotEmpty) {
        emit(AuthAuthenticated(result.user));
      } else {
        emit(const AuthRegistrationCompleted(
          'Organisation registered successfully. Please sign in.',
        ));
      }
    } on Failure catch (failure) {
      emit(AuthFailure(failure.message, fieldErrors: failure.fieldErrors));
    } catch (e) {
      emit(AuthFailure(Failure.fromException(e).message));
    }
  }

  void _onSessionUserUpdated(
    SessionUserUpdated event,
    Emitter<AuthState> emit,
  ) {
    emit(AuthAuthenticated(event.user));
  }

  Future<void> _onSessionExpired(
    SessionExpired event,
    Emitter<AuthState> emit,
  ) async {
    _profileRepository?.clearCache();
    if (state is! AuthAuthenticated) return;
    emit(const AuthUnauthenticated(
      message: 'Your session expired. Please sign in again.',
    ));
  }

  Future<void> _onLogoutRequested(
    LogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    _profileRepository?.clearCache();
    await _authRepository.logout();
    emit(const AuthUnauthenticated());
  }
}
