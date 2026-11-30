import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/result.dart';
import '../../domain/entities/auth_change.dart';
import '../../domain/usecases/auth_usecases.dart';

// ----------------------------------------------------------------- Events ---

sealed class AuthFormEvent extends Equatable {
  const AuthFormEvent();
}

final class LoginSubmitted extends AuthFormEvent {
  const LoginSubmitted({required this.email, required this.password});

  final String email;
  final String password;

  @override
  List<Object?> get props => [email, password];
}

final class RegisterSubmitted extends AuthFormEvent {
  const RegisterSubmitted({
    required this.fullName,
    required this.email,
    required this.password,
  });

  final String fullName;
  final String email;
  final String password;

  @override
  List<Object?> get props => [fullName, email, password];
}

final class PasswordResetSubmitted extends AuthFormEvent {
  const PasswordResetSubmitted(this.email);

  final String email;

  @override
  List<Object?> get props => [email];
}

final class PasswordUpdateSubmitted extends AuthFormEvent {
  const PasswordUpdateSubmitted(this.newPassword);

  final String newPassword;

  @override
  List<Object?> get props => [newPassword];
}

// ------------------------------------------------------------------ State ---

enum AuthFormStatus { initial, submitting, success, failure }

class AuthFormState extends Equatable {
  const AuthFormState({
    this.status = AuthFormStatus.initial,
    this.errorMessage,
    this.needsEmailConfirmation = false,
  });

  final AuthFormStatus status;
  final String? errorMessage;

  /// After registering: true when Supabase sent a confirmation email.
  final bool needsEmailConfirmation;

  bool get isSubmitting => status == AuthFormStatus.submitting;

  @override
  List<Object?> get props => [status, errorMessage, needsEmailConfirmation];
}

// ------------------------------------------------------------------- Bloc ---

/// Handles submitting the login, register, forgot-password and new-password
/// forms. Each auth screen gets its own instance.
///
/// Successful login/register does not navigate by itself: Supabase emits a
/// new session, AuthBloc picks it up, and AuthGate shows the home screen.
class AuthFormBloc extends Bloc<AuthFormEvent, AuthFormState> {
  AuthFormBloc({
    required this._loginUser,
    required this._registerUser,
    required this._resetPassword,
    required this._updatePassword,
  }) : super(const AuthFormState()) {
    on<LoginSubmitted>(_onLogin);
    on<RegisterSubmitted>(_onRegister);
    on<PasswordResetSubmitted>(_onPasswordReset);
    on<PasswordUpdateSubmitted>(_onPasswordUpdate);
  }

  final LoginUserUseCase _loginUser;
  final RegisterUserUseCase _registerUser;
  final ResetPasswordUseCase _resetPassword;
  final UpdatePasswordUseCase _updatePassword;

  Future<void> _onLogin(LoginSubmitted event, Emitter<AuthFormState> emit) {
    return _submit(
      emit,
      () =>
          _loginUser(LoginParams(email: event.email, password: event.password)),
    );
  }

  Future<void> _onRegister(
    RegisterSubmitted event,
    Emitter<AuthFormState> emit,
  ) async {
    emit(const AuthFormState(status: AuthFormStatus.submitting));
    final result = await _registerUser(
      RegisterParams(
        fullName: event.fullName,
        email: event.email,
        password: event.password,
      ),
    );
    emit(
      result.fold(
        (failure) => AuthFormState(
          status: AuthFormStatus.failure,
          errorMessage: failure.message,
        ),
        (outcome) => AuthFormState(
          status: AuthFormStatus.success,
          needsEmailConfirmation: outcome == SignUpOutcome.confirmationRequired,
        ),
      ),
    );
  }

  Future<void> _onPasswordReset(
    PasswordResetSubmitted event,
    Emitter<AuthFormState> emit,
  ) {
    return _submit(emit, () => _resetPassword(event.email));
  }

  Future<void> _onPasswordUpdate(
    PasswordUpdateSubmitted event,
    Emitter<AuthFormState> emit,
  ) {
    return _submit(emit, () => _updatePassword(event.newPassword));
  }

  Future<void> _submit<T>(
    Emitter<AuthFormState> emit,
    Future<Result<T>> Function() action,
  ) async {
    emit(const AuthFormState(status: AuthFormStatus.submitting));
    final result = await action();
    emit(
      result.fold(
        (failure) => AuthFormState(
          status: AuthFormStatus.failure,
          errorMessage: failure.message,
        ),
        (_) => const AuthFormState(status: AuthFormStatus.success),
      ),
    );
  }
}
