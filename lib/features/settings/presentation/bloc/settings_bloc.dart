import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/health_status_model.dart';
import 'package:taskflow_mobile/core/network/health_repository.dart';
import 'package:taskflow_mobile/core/storage/preferences_storage.dart';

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

class ServerHealthRequested extends SettingsEvent {
  const ServerHealthRequested();
}

class SettingsState extends Equatable {
  const SettingsState({
    this.themeMode = ThemeMode.light,
    this.healthStatus,
    this.isCheckingHealth = false,
    this.healthError,
  });

  final ThemeMode themeMode;
  final HealthStatusModel? healthStatus;
  final bool isCheckingHealth;
  final String? healthError;

  SettingsState copyWith({
    ThemeMode? themeMode,
    HealthStatusModel? healthStatus,
    bool? isCheckingHealth,
    String? healthError,
    bool clearHealthError = false,
  }) {
    return SettingsState(
      themeMode: themeMode ?? this.themeMode,
      healthStatus: healthStatus ?? this.healthStatus,
      isCheckingHealth: isCheckingHealth ?? this.isCheckingHealth,
      healthError:
          clearHealthError ? null : (healthError ?? this.healthError),
    );
  }

  @override
  List<Object?> get props =>
      [themeMode, healthStatus, isCheckingHealth, healthError];
}

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  SettingsBloc({
    required PreferencesStorage preferencesStorage,
    required HealthRepository healthRepository,
  })  : _preferencesStorage = preferencesStorage,
        _healthRepository = healthRepository,
        super(SettingsState(themeMode: preferencesStorage.getThemeMode())) {
    on<SettingsLoaded>(_onSettingsLoaded);
    on<ThemeModeChanged>(_onThemeModeChanged);
    on<ServerHealthRequested>(_onServerHealthRequested);
  }

  final PreferencesStorage _preferencesStorage;
  final HealthRepository _healthRepository;

  void _onSettingsLoaded(
    SettingsLoaded event,
    Emitter<SettingsState> emit,
  ) {
    emit(state.copyWith(
      themeMode: _preferencesStorage.getThemeMode(),
      clearHealthError: true,
    ));
  }

  Future<void> _onThemeModeChanged(
    ThemeModeChanged event,
    Emitter<SettingsState> emit,
  ) async {
    await _preferencesStorage.setThemeMode(event.themeMode);
    emit(state.copyWith(themeMode: event.themeMode));
  }

  Future<void> _onServerHealthRequested(
    ServerHealthRequested event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(isCheckingHealth: true, clearHealthError: true));
    try {
      final status = await _healthRepository.checkHealth();
      emit(state.copyWith(
        healthStatus: status,
        isCheckingHealth: false,
      ));
    } on Failure catch (f) {
      emit(state.copyWith(
        isCheckingHealth: false,
        healthError: f.message,
      ));
    } catch (e) {
      emit(state.copyWith(
        isCheckingHealth: false,
        healthError: Failure.fromException(e).message,
      ));
    }
  }
}
