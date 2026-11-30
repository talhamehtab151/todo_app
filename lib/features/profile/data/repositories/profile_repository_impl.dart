import '../../../../core/errors/error_mapper.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/profile.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/profile_remote_data_source.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  const ProfileRepositoryImpl(this._remote);

  final ProfileRemoteDataSource _remote;

  @override
  Future<Result<Profile>> getProfile() =>
      ErrorMapper.guard(_remote.fetchProfile);

  @override
  Future<Result<Profile>> updateFullName(String fullName) =>
      ErrorMapper.guard(() => _remote.updateFullName(fullName));
}
