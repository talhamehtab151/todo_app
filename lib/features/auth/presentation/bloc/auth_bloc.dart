import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/usecases/usecase.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/auth_change.dart';
import '../../domain/usecases/auth_usecases.dart';

// ----------------------------------------------------------------- Events ---

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// Start listening to session changes. Dispatched once at app start.
final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

final class _AuthChangeReceived extends AuthEvent {
  const _AuthChangeReceived(this.change);

  final AuthChange change;

  @override
  List<Object?> get props => [change];
}

// ------------------------------------------------------------------ State ---

enum AuthStatus { unknown, authenticated, unauthenticated, passwordRecovery }

class AuthState extends Equatable {
  const AuthState._(this.status, [this.user]);

  const AuthState.unknown() : this._(AuthStatus.unknown);

  const AuthState.authenticated(AppUser user)
    : this._(AuthStatus.authenticated, user);

  const AuthState.unauthenticated() : this._(AuthStatus.unauthenticated);

  const AuthState.passwordRecovery(AppUser user)
    : this._(AuthStatus.passwordRecovery, user);

  final AuthStatus status;
  final AppUser? user;

  @override
  List<Object?> get props => [status, user];
}

// ------------------------------------------------------------------- Bloc ---

/// App-wide session state. The AuthGate widget listens to it and shows the
/// splash, login, password-reset or home screens.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required this._watchAuthChanges, required this._logoutUser})
    : super(const AuthState.unknown()) {
    on<AuthStarted>(_onStarted);
    on<_AuthChangeReceived>(_onChangeReceived);
    on<AuthLogoutRequested>(_onLogoutRequested);
  }

  final WatchAuthChangesUseCase _watchAuthChanges;
  final LogoutUserUseCase _logoutUser;
  StreamSubscription<AuthChange>? _subscription;

  void _onStarted(AuthStarted event, Emitter<AuthState> emit) {
    _subscription ??= _watchAuthChanges().listen(
      (change) => add(_AuthChangeReceived(change)),
    );
  }

  void _onChangeReceived(_AuthChangeReceived event, Emitter<AuthState> emit) {
    switch (event.change) {
      case AuthPasswordRecovery(:final user):
        emit(AuthState.passwordRecovery(user));
      case AuthUserChanged(:final user?):
        emit(AuthState.authenticated(user));
      case AuthUserChanged(user: null):
        emit(const AuthState.unauthenticated());
    }
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    // Even if the network call fails, the local session is cleared by
    // Supabase, and the stream then emits "signed out".
    await _logoutUser(const NoParams());
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
