import '../../../../core/errors/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/profile.dart';
import '../repositories/profile_repository.dart';

class UpdateProfileUseCase implements UseCase<Profile, String> {
  const UpdateProfileUseCase(this._repository);

  final ProfileRepository _repository;

  @override
  Future<Result<Profile>> call(String fullName) async {
    final name = fullName.trim();
    if (name.length < 2) {
      return const Err(ValidationFailure('Name is too short.'));
    }
    if (name.length > 100) {
      return const Err(ValidationFailure('Name is too long.'));
    }
    return _repository.updateFullName(name);
  }
}
