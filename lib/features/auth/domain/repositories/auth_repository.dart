import '../../../../core/utils/result.dart';
import '../entities/app_user.dart';
import '../entities/auth_change.dart';

/// What the app needs from an authentication backend.
///
/// The domain layer only knows this contract. The Supabase implementation
/// lives in the data layer (AuthRepositoryImpl).
abstract interface class AuthRepository {
  /// Emits the current session state first, then every change.
  Stream<AuthChange> watchAuthChanges();

  AppUser? get currentUser;

  Future<Result<SignUpOutcome>> register({
    required String fullName,
    required String email,
    required String password,
  });

  Future<Result<AppUser>> login({
    required String email,
    required String password,
  });

  Future<Result<void>> logout();

  Future<Result<void>> sendPasswordResetEmail(String email);

  Future<Result<void>> updatePassword(String newPassword);
}
