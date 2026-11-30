import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/storage/preferences_storage.dart';
import 'package:taskflow_mobile/features/profile/data/repositories/profile_repository.dart';

sealed class SettingsEvent extends Equatable {
  const SettingsEvent();

  @override
  List<Object?> get props => [];
}

class SettingsLoaded extends SettingsEvent {
  const SettingsLoaded();
}

class ThemeModeChanged extends SettingsEvent {
  const ThemeModeChanged(this.themeMode);

  final ThemeMode themeMode;

  @override
  List<Object?> get props => [themeMode];
}

class PasswordChangeSubmitted extends SettingsEvent {
  const PasswordChangeSubmitted({
    required this.currentPassword,
    required this.newPassword,
  });

  final String currentPassword;
  final String newPassword;

  @override
  List<Object?> get props => [currentPassword, newPassword];
}

enum SettingsActionStatus { idle, submitting, success, failure }

class SettingsState extends Equatable {
  const SettingsState({
    this.themeMode = ThemeMode.system,
    this.actionStatus = SettingsActionStatus.idle,
    this.message,
  });

  final ThemeMode themeMode;
  final SettingsActionStatus actionStatus;
  final String? message;

  SettingsState copyWith({
    ThemeMode? themeMode,
    SettingsActionStatus? actionStatus,
    String? message,
    bool clearMessage = false,
  }) {
    return SettingsState(
      themeMode: themeMode ?? this.themeMode,
      actionStatus: actionStatus ?? this.actionStatus,
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  @override
  List<Object?> get props => [themeMode, actionStatus, message];
}

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  SettingsBloc({
    required PreferencesStorage preferencesStorage,
    required ProfileRepository profileRepository,
  })  : _preferencesStorage = preferencesStorage,
        _profileRepository = profileRepository,
        super(SettingsState(themeMode: preferencesStorage.getThemeMode())) {
    on<SettingsLoaded>(_onSettingsLoaded);
    on<ThemeModeChanged>(_onThemeModeChanged);
    on<PasswordChangeSubmitted>(_onPasswordChangeSubmitted);
  }

  final PreferencesStorage _preferencesStorage;
  final ProfileRepository _profileRepository;

  void _onSettingsLoaded(
    SettingsLoaded event,
    Emitter<SettingsState> emit,
  ) {
    emit(state.copyWith(
      themeMode: _preferencesStorage.getThemeMode(),
      actionStatus: SettingsActionStatus.idle,
      clearMessage: true,
    ));
  }

  Future<void> _onThemeModeChanged(
    ThemeModeChanged event,
    Emitter<SettingsState> emit,
  ) async {
    await _preferencesStorage.setThemeMode(event.themeMode);
    emit(state.copyWith(
      themeMode: event.themeMode,
      actionStatus: SettingsActionStatus.idle,
      clearMessage: true,
    ));
  }

  Future<void> _onPasswordChangeSubmitted(
    PasswordChangeSubmitted event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(
      actionStatus: SettingsActionStatus.submitting,
      clearMessage: true,
    ));
    try {
      await _profileRepository.changePassword(
        currentPassword: event.currentPassword,
        newPassword: event.newPassword,
      );
      emit(state.copyWith(
        actionStatus: SettingsActionStatus.success,
        message: 'Password updated successfully.',
      ));
    } on Failure catch (f) {
      emit(state.copyWith(
        actionStatus: SettingsActionStatus.failure,
        message: f.message,
      ));
    } catch (e) {
      emit(state.copyWith(
        actionStatus: SettingsActionStatus.failure,
        message: Failure.fromException(e).message,
      ));
    }
  }
}
