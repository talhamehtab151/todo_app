import 'dart:developer' as developer;

import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../../../../core/errors/error_mapper.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/auth_change.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';
import '../models/app_user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._remote);

  final AuthRemoteDataSource _remote;

  @override
  Stream<AuthChange> watchAuthChanges() {
    return _remote.authStateChanges
        .map<AuthChange>((state) {
          final user = state.session?.user;
          final appUser = user == null
              ? null
              : AppUserModel.fromSupabaseUser(user);

          if (state.event == supabase.AuthChangeEvent.passwordRecovery &&
              appUser != null) {
            return AuthPasswordRecovery(appUser);
          }
          return AuthUserChanged(appUser);
        })
        .handleError((Object error, StackTrace stackTrace) {
          // e.g. an expired or invalid email link. The session simply stays as
          // it was, so we log it instead of crashing the stream.
          developer.log(
            'Auth state stream error',
            name: 'AuthRepository',
            error: error,
            stackTrace: stackTrace,
          );
        });
  }

  @override
  AppUser? get currentUser {
    final user = _remote.currentUser;
    return user == null ? null : AppUserModel.fromSupabaseUser(user);
  }

  @override
  Future<Result<SignUpOutcome>> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _remote.signUp(
        fullName: fullName,
        email: email,
        password: password,
      );

      // When "Confirm email" is on, Supabase does not reveal whether an
      // email is already registered (to protect privacy). Instead it returns
      // a user with no identities. We treat that as "already exists".
      final identities = response.user?.identities;
      if (response.user != null && identities != null && identities.isEmpty) {
        return const Err(
          AuthFailure('An account with this email already exists.'),
        );
      }

      return Ok(
        response.session != null
            ? SignUpOutcome.signedIn
            : SignUpOutcome.confirmationRequired,
      );
    } catch (error, stackTrace) {
      return Err(ErrorMapper.map(error, stackTrace));
    }
  }

  @override
  Future<Result<AppUser>> login({
    required String email,
    required String password,
  }) {
    return ErrorMapper.guard(() async {
      final response = await _remote.signIn(email: email, password: password);
      final user = response.user;
      if (user == null) {
        throw const supabase.AuthException(
          'Invalid login credentials',
          code: 'invalid_credentials',
        );
      }
      return AppUserModel.fromSupabaseUser(user);
    });
  }

  @override
  Future<Result<void>> logout() => ErrorMapper.guard(_remote.signOut);

  @override
  Future<Result<void>> sendPasswordResetEmail(String email) =>
      ErrorMapper.guard(() => _remote.sendPasswordResetEmail(email));

  @override
  Future<Result<void>> updatePassword(String newPassword) =>
      ErrorMapper.guard(() => _remote.updatePassword(newPassword));
}
