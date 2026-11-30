import 'package:equatable/equatable.dart';

import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/app_user.dart';
import '../entities/auth_change.dart';
import '../repositories/auth_repository.dart';

// Each auth use case is tiny, so they share one file. Each class still has a
// single responsibility and can be injected and mocked on its own.

class RegisterParams extends Equatable {
  const RegisterParams({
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

class RegisterUserUseCase implements UseCase<SignUpOutcome, RegisterParams> {
  const RegisterUserUseCase(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<SignUpOutcome>> call(RegisterParams params) {
    return _repository.register(
      fullName: params.fullName.trim(),
      email: params.email.trim().toLowerCase(),
      password: params.password,
    );
  }
}

class LoginParams extends Equatable {
  const LoginParams({required this.email, required this.password});

  final String email;
  final String password;

  @override
  List<Object?> get props => [email, password];
}

class LoginUserUseCase implements UseCase<AppUser, LoginParams> {
  const LoginUserUseCase(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<AppUser>> call(LoginParams params) {
    return _repository.login(
      email: params.email.trim().toLowerCase(),
      password: params.password,
    );
  }
}

class LogoutUserUseCase implements UseCase<void, NoParams> {
  const LogoutUserUseCase(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<void>> call(NoParams params) => _repository.logout();
}

/// Sends the "reset your password" email.
class ResetPasswordUseCase implements UseCase<void, String> {
  const ResetPasswordUseCase(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<void>> call(String email) =>
      _repository.sendPasswordResetEmail(email.trim().toLowerCase());
}

/// Sets a new password for the signed-in user (after a reset link, or from
/// Settings).
class UpdatePasswordUseCase implements UseCase<void, String> {
  const UpdatePasswordUseCase(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<void>> call(String newPassword) =>
      _repository.updatePassword(newPassword);
}

class WatchAuthChangesUseCase {
  const WatchAuthChangesUseCase(this._repository);

  final AuthRepository _repository;

  Stream<AuthChange> call() => _repository.watchAuthChanges();
}
