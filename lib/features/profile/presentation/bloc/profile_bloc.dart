import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/usecases/usecase.dart';
import '../../domain/entities/profile.dart';
import '../../domain/usecases/get_profile_usecase.dart';
import '../../domain/usecases/update_profile_usecase.dart';

// ----------------------------------------------------------------- Events ---

sealed class ProfileEvent extends Equatable {
  const ProfileEvent();

  @override
  List<Object?> get props => [];
}

final class ProfileLoadRequested extends ProfileEvent {
  const ProfileLoadRequested();
}

final class ProfileNameUpdateRequested extends ProfileEvent {
  const ProfileNameUpdateRequested(this.fullName);

  final String fullName;

  @override
  List<Object?> get props => [fullName];
}

// ------------------------------------------------------------------ State ---

enum ProfileStatus { initial, loading, success, failure }

class ProfileState extends Equatable {
  const ProfileState({
    this.status = ProfileStatus.initial,
    this.profile,
    this.errorMessage,
    this.isSaving = false,
    this.notice,
  });

  final ProfileStatus status;
  final Profile? profile;
  final String? errorMessage;
  final bool isSaving;

  /// One-off feedback message (shown as a snackbar).
  final ProfileNotice? notice;

  ProfileState copyWith({
    ProfileStatus? status,
    Profile? profile,
    String? errorMessage,
    bool? isSaving,
    ProfileNotice? notice,
  }) {
    return ProfileState(
      status: status ?? this.status,
      profile: profile ?? this.profile,
      errorMessage: errorMessage,
      isSaving: isSaving ?? this.isSaving,
      notice: notice ?? this.notice,
    );
  }

  @override
  List<Object?> get props => [status, profile, errorMessage, isSaving, notice];
}

class ProfileNotice extends Equatable {
  const ProfileNotice(this.id, this.message, {this.isError = false});

  final int id;
  final String message;
  final bool isError;

  @override
  List<Object?> get props => [id, message, isError];
}

// ------------------------------------------------------------------- Bloc ---

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  ProfileBloc({required this._getProfile, required this._updateProfile})
    : super(const ProfileState()) {
    on<ProfileLoadRequested>(_onLoad);
    on<ProfileNameUpdateRequested>(_onUpdateName);
  }

  final GetProfileUseCase _getProfile;
  final UpdateProfileUseCase _updateProfile;
  int _noticeCounter = 0;

  Future<void> _onLoad(
    ProfileLoadRequested event,
    Emitter<ProfileState> emit,
  ) async {
    emit(state.copyWith(status: ProfileStatus.loading));
    final result = await _getProfile(const NoParams());
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: ProfileStatus.failure,
          errorMessage: failure.message,
        ),
        (profile) =>
            state.copyWith(status: ProfileStatus.success, profile: profile),
      ),
    );
  }

  Future<void> _onUpdateName(
    ProfileNameUpdateRequested event,
    Emitter<ProfileState> emit,
  ) async {
    emit(state.copyWith(isSaving: true));
    final result = await _updateProfile(event.fullName);
    emit(
      result.fold(
        (failure) => state.copyWith(
          isSaving: false,
          notice: ProfileNotice(
            ++_noticeCounter,
            failure.message,
            isError: true,
          ),
        ),
        (profile) => state.copyWith(
          isSaving: false,
          status: ProfileStatus.success,
          profile: profile,
          notice: ProfileNotice(++_noticeCounter, 'Profile updated.'),
        ),
      ),
    );
  }
}
