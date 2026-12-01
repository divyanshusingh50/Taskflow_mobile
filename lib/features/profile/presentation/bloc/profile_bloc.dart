import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';
import 'package:taskflow_mobile/features/profile/data/repositories/profile_repository.dart';

sealed class ProfileEvent extends Equatable {
  const ProfileEvent();

  @override
  List<Object?> get props => [];
}

class ProfileRequested extends ProfileEvent {
  const ProfileRequested();
}

class ProfileUpdateSubmitted extends ProfileEvent {
  const ProfileUpdateSubmitted({
    required this.uid,
    required this.name,
    this.profileImage,
  });

  final String uid;
  final String name;
  final String? profileImage;

  @override
  List<Object?> get props => [uid, name, profileImage];
}

enum ProfileStatus { initial, loading, loaded, submitting, saved, failure }

class ProfileState extends Equatable {
  const ProfileState({
    this.status = ProfileStatus.initial,
    this.user,
    this.errorMessage,
  });

  final ProfileStatus status;
  final UserModel? user;
  final String? errorMessage;

  ProfileState copyWith({
    ProfileStatus? status,
    UserModel? user,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ProfileState(
      status: status ?? this.status,
      user: user ?? this.user,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, user, errorMessage];
}

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  ProfileBloc({required ProfileRepository profileRepository})
      : _profileRepository = profileRepository,
        super(const ProfileState()) {
    on<ProfileRequested>(_onProfileRequested);
    on<ProfileUpdateSubmitted>(_onProfileUpdateSubmitted);
  }

  final ProfileRepository _profileRepository;

  Future<void> _onProfileRequested(
    ProfileRequested event,
    Emitter<ProfileState> emit,
  ) async {
    emit(state.copyWith(status: ProfileStatus.loading, clearError: true));
    try {
      final user = await _profileRepository.getProfile();
      emit(state.copyWith(status: ProfileStatus.loaded, user: user));
    } on Failure catch (f) {
      emit(state.copyWith(status: ProfileStatus.failure, errorMessage: f.message));
    } catch (e) {
      emit(state.copyWith(
        status: ProfileStatus.failure,
        errorMessage: Failure.fromException(e).message,
      ));
    }
  }

  Future<void> _onProfileUpdateSubmitted(
    ProfileUpdateSubmitted event,
    Emitter<ProfileState> emit,
  ) async {
    emit(state.copyWith(status: ProfileStatus.submitting, clearError: true));
    try {
      final updated = await _profileRepository.updateProfile(
        uid: event.uid,
        name: event.name,
        profileImage: event.profileImage,
      );
      emit(state.copyWith(status: ProfileStatus.saved, user: updated));
    } on Failure catch (f) {
      emit(state.copyWith(status: ProfileStatus.failure, errorMessage: f.message));
    } catch (e) {
      emit(state.copyWith(
        status: ProfileStatus.failure,
        errorMessage: Failure.fromException(e).message,
      ));
    }
  }
}
