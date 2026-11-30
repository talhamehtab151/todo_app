import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:todo_app/core/errors/failures.dart';
import 'package:todo_app/core/usecases/usecase.dart';
import 'package:todo_app/core/utils/result.dart';
import 'package:todo_app/features/auth/domain/entities/app_user.dart';
import 'package:todo_app/features/auth/domain/entities/auth_change.dart';
import 'package:todo_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:todo_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:todo_app/features/auth/presentation/bloc/auth_form_bloc.dart';

class MockWatchAuthChanges extends Mock implements WatchAuthChangesUseCase {}

class MockLogoutUser extends Mock implements LogoutUserUseCase {}

class MockLoginUser extends Mock implements LoginUserUseCase {}

class MockRegisterUser extends Mock implements RegisterUserUseCase {}

class MockResetPassword extends Mock implements ResetPasswordUseCase {}

class MockUpdatePassword extends Mock implements UpdatePasswordUseCase {}

void main() {
  const user = AppUser(id: 'user-1', email: 'jane@example.com');

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(const LoginParams(email: '', password: ''));
    registerFallbackValue(
      const RegisterParams(fullName: '', email: '', password: ''),
    );
  });

  group('AuthBloc', () {
    late MockWatchAuthChanges watchAuthChanges;
    late MockLogoutUser logoutUser;
    late StreamController<AuthChange> changes;

    setUp(() {
      watchAuthChanges = MockWatchAuthChanges();
      logoutUser = MockLogoutUser();
      changes = StreamController<AuthChange>();
      when(() => watchAuthChanges()).thenAnswer((_) => changes.stream);
      when(() => logoutUser(any())).thenAnswer((_) async => const Ok(null));
    });

    // Not awaited: close() never completes for a stream nobody listened to.
    tearDown(() => unawaited(changes.close()));

    AuthBloc buildBloc() =>
        AuthBloc(watchAuthChanges: watchAuthChanges, logoutUser: logoutUser);

    test('starts in the unknown state (splash)', () {
      expect(buildBloc().state, const AuthState.unknown());
    });

    blocTest<AuthBloc, AuthState>(
      'follows session changes: signed in → recovery → signed out',
      build: buildBloc,
      act: (bloc) async {
        bloc.add(const AuthStarted());
        await Future<void>.delayed(Duration.zero);
        changes
          ..add(const AuthUserChanged(user))
          ..add(const AuthPasswordRecovery(user))
          ..add(const AuthUserChanged(null));
      },
      expect: () => const [
        AuthState.authenticated(user),
        AuthState.passwordRecovery(user),
        AuthState.unauthenticated(),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'AuthLogoutRequested calls the logout use case',
      build: buildBloc,
      act: (bloc) => bloc.add(const AuthLogoutRequested()),
      verify: (_) => verify(() => logoutUser(const NoParams())).called(1),
    );
  });

  group('AuthFormBloc', () {
    late MockLoginUser loginUser;
    late MockRegisterUser registerUser;

    setUp(() {
      loginUser = MockLoginUser();
      registerUser = MockRegisterUser();
    });

    AuthFormBloc buildBloc() => AuthFormBloc(
      loginUser: loginUser,
      registerUser: registerUser,
      resetPassword: MockResetPassword(),
      updatePassword: MockUpdatePassword(),
    );

    blocTest<AuthFormBloc, AuthFormState>(
      'login success',
      setUp: () =>
          when(() => loginUser(any())).thenAnswer((_) async => const Ok(user)),
      build: buildBloc,
      act: (bloc) =>
          bloc.add(const LoginSubmitted(email: 'a@b.com', password: 'pw')),
      expect: () => const [
        AuthFormState(status: AuthFormStatus.submitting),
        AuthFormState(status: AuthFormStatus.success),
      ],
    );

    blocTest<AuthFormBloc, AuthFormState>(
      'login failure shows the failure message',
      setUp: () => when(() => loginUser(any())).thenAnswer(
        (_) async => const Err(AuthFailure('Incorrect email or password.')),
      ),
      build: buildBloc,
      act: (bloc) =>
          bloc.add(const LoginSubmitted(email: 'a@b.com', password: 'pw')),
      expect: () => const [
        AuthFormState(status: AuthFormStatus.submitting),
        AuthFormState(
          status: AuthFormStatus.failure,
          errorMessage: 'Incorrect email or password.',
        ),
      ],
    );

    blocTest<AuthFormBloc, AuthFormState>(
      'register flags when email confirmation is required',
      setUp: () => when(
        () => registerUser(any()),
      ).thenAnswer((_) async => const Ok(SignUpOutcome.confirmationRequired)),
      build: buildBloc,
      act: (bloc) => bloc.add(
        const RegisterSubmitted(
          fullName: 'Jane',
          email: 'a@b.com',
          password: 'secret123',
        ),
      ),
      expect: () => const [
        AuthFormState(status: AuthFormStatus.submitting),
        AuthFormState(
          status: AuthFormStatus.success,
          needsEmailConfirmation: true,
        ),
      ],
    );
  });
}
