import 'package:equatable/equatable.dart';

import 'app_user.dart';

/// Something that changed about the authentication session.
sealed class AuthChange extends Equatable {
  const AuthChange();
}

/// Signed in, signed out, token refreshed or user updated.
/// [user] is null when nobody is signed in.
final class AuthUserChanged extends AuthChange {
  const AuthUserChanged(this.user);

  final AppUser? user;

  @override
  List<Object?> get props => [user];
}

/// The user opened a password-reset link and must now choose a new password.
final class AuthPasswordRecovery extends AuthChange {
  const AuthPasswordRecovery(this.user);

  final AppUser user;

  @override
  List<Object?> get props => [user];
}

/// Result of registering: either signed in immediately, or Supabase sent a
/// confirmation email first (the default for new Supabase projects).
enum SignUpOutcome { signedIn, confirmationRequired }
