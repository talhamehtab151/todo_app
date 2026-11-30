import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:todo_app/core/errors/failures.dart';
import 'package:todo_app/core/utils/result.dart';
import 'package:todo_app/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:todo_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:todo_app/features/auth/domain/entities/auth_change.dart';

class MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}

User _user({List<UserIdentity>? identities}) => User(
  id: 'user-1',
  appMetadata: const {},
  userMetadata: const {'full_name': 'Jane Doe'},
  aud: 'authenticated',
  email: 'jane@example.com',
  createdAt: '2026-12-01T00:00:00Z',
  identities: identities,
);

UserIdentity _identity() => const UserIdentity(
  id: 'i1',
  userId: 'user-1',
  identityData: {},
  identityId: 'i1',
  provider: 'email',
  createdAt: '2026-12-01T00:00:00Z',
  lastSignInAt: '2026-12-01T00:00:00Z',
);

Session _session(User user) =>
    Session(accessToken: 'token', tokenType: 'bearer', user: user);

void main() {
  late MockAuthRemoteDataSource remote;
  late AuthRepositoryImpl repository;

  setUp(() {
    remote = MockAuthRemoteDataSource();
    repository = AuthRepositoryImpl(remote);
  });

  Future<Result<SignUpOutcome>> register() => repository.register(
    fullName: 'Jane Doe',
    email: 'jane@example.com',
    password: 'secret123',
  );

  void stubSignUp(AuthResponse response) => when(
    () => remote.signUp(
      fullName: any(named: 'fullName'),
      email: any(named: 'email'),
      password: any(named: 'password'),
    ),
  ).thenAnswer((_) async => response);

  group('register', () {
    test('returns confirmationRequired when no session is created', () async {
      stubSignUp(AuthResponse(user: _user(identities: [_identity()])));

      final result = await register();

      expect((result as Ok).value, SignUpOutcome.confirmationRequired);
    });

    test('returns signedIn when Supabase creates a session', () async {
      final user = _user(identities: [_identity()]);
      stubSignUp(AuthResponse(session: _session(user)));

      final result = await register();

      expect((result as Ok).value, SignUpOutcome.signedIn);
    });

    test('detects a duplicate email (user with no identities)', () async {
      stubSignUp(AuthResponse(user: _user(identities: const [])));

      final result = await register();

      expect(
        (result as Err).failure,
        const AuthFailure('An account with this email already exists.'),
      );
    });

    test('maps "user_already_exists" to a friendly message', () async {
      when(
        () => remote.signUp(
          fullName: any(named: 'fullName'),
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenThrow(
        const AuthException(
          'User already registered',
          code: 'user_already_exists',
        ),
      );

      final result = await register();

      expect(
        (result as Err).failure.message,
        'An account with this email already exists.',
      );
    });
  });

  group('login', () {
    test('returns the user on success', () async {
      final user = _user();
      when(
        () => remote.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => AuthResponse(session: _session(user)));

      final result = await repository.login(email: 'a@b.com', password: 'x');

      final appUser = (result as Ok).value;
      expect(appUser.id, 'user-1');
      expect(appUser.fullName, 'Jane Doe');
    });

    test('maps invalid credentials to a friendly message', () async {
      when(
        () => remote.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenThrow(
        const AuthException(
          'Invalid login credentials',
          code: 'invalid_credentials',
        ),
      );

      final result = await repository.login(email: 'a@b.com', password: 'x');

      expect(
        (result as Err).failure,
        const AuthFailure('Incorrect email or password.'),
      );
    });

    test('maps network errors to NetworkFailure', () async {
      when(
        () => remote.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenThrow(AuthRetryableFetchException());

      final result = await repository.login(email: 'a@b.com', password: 'x');

      expect((result as Err).failure, isA<NetworkFailure>());
    });
  });

  group('watchAuthChanges', () {
    test('maps sign in, password recovery and sign out', () async {
      final user = _user();
      when(() => remote.authStateChanges).thenAnswer(
        (_) => Stream.fromIterable([
          AuthState(AuthChangeEvent.signedIn, _session(user)),
          AuthState(AuthChangeEvent.passwordRecovery, _session(user)),
          const AuthState(AuthChangeEvent.signedOut, null),
        ]),
      );

      final changes = await repository.watchAuthChanges().toList();

      expect(changes[0], isA<AuthUserChanged>());
      expect((changes[0] as AuthUserChanged).user?.id, 'user-1');
      expect(changes[1], isA<AuthPasswordRecovery>());
      expect(changes[2], const AuthUserChanged(null));
    });
  });
}
