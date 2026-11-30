import '../../../../core/utils/result.dart';
import '../entities/profile.dart';

abstract interface class ProfileRepository {
  /// Profile of the signed-in user.
  Future<Result<Profile>> getProfile();

  Future<Result<Profile>> updateFullName(String fullName);
}
