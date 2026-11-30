import 'package:equatable/equatable.dart';

/// A user-safe description of something that went wrong.
///
/// Repositories turn raw exceptions (Supabase, network, ...) into a Failure,
/// so the layers above never see technical error details.
sealed class Failure extends Equatable {
  const Failure(this.message);

  /// Message that is safe to show to the user.
  final String message;

  @override
  List<Object?> get props => [message];
}

/// Wrong credentials, duplicate email, weak password, expired session...
final class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

/// No internet, DNS failure, timeout.
final class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message =
        'No internet connection. Please check your network and try again.',
  ]);
}

/// The backend answered with an error we did not expect.
final class ServerFailure extends Failure {
  const ServerFailure([
    super.message = 'Something went wrong on our side. Please try again.',
  ]);
}

/// The record does not exist (or the user is not allowed to see it).
final class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'This item no longer exists.']);
}

/// Row Level Security or a missing grant blocked the request.
final class PermissionFailure extends Failure {
  const PermissionFailure([
    super.message = "You don't have permission to do that.",
  ]);
}

/// Input that breaks a business rule (e.g. empty title).
final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// Anything else. The original error is kept for logging only.
final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([
    super.message = 'An unexpected error occurred. Please try again.',
  ]);
}
