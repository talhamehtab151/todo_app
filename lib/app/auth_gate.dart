import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/splash_screen.dart';
import '../features/auth/presentation/screens/update_password_screen.dart';
import '../features/profile/presentation/bloc/profile_bloc.dart';
import '../features/todos/presentation/bloc/todo_bloc.dart';
import '../injection_container.dart';
import 'home_shell.dart';

/// Decides what to show based on the session. This is the app's redirect
/// logic: logged-in users go to Home, everyone else to Login.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (previous, current) => previous.status != current.status,
      // Screens pushed on top (Register, Forgot password) are closed when the
      // session changes, so the user lands on the right screen.
      listener: (context, state) =>
          Navigator.of(context).popUntil((route) => route.isFirst),
      builder: (context, state) {
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: switch (state.status) {
            AuthStatus.unknown => const SplashScreen(),
            AuthStatus.unauthenticated => const LoginScreen(),
            AuthStatus.passwordRecovery => const UpdatePasswordScreen(),
            AuthStatus.authenticated => _AuthenticatedScope(
              key: ValueKey(state.user!.id),
            ),
          },
        );
      },
    );
  }
}

/// Everything that only exists while a user is logged in.
///
/// TodoBloc and ProfileBloc are created here and disposed on logout, which
/// also cancels the realtime subscription and clears the previous user's data
/// from memory. The `key` (user id) guarantees a fresh scope per user.
///
/// It has its own Navigator so screens pushed from Home (details, edit, ...)
/// can still read these BLoCs.
class _AuthenticatedScope extends StatefulWidget {
  const _AuthenticatedScope({super.key});

  @override
  State<_AuthenticatedScope> createState() => _AuthenticatedScopeState();
}

class _AuthenticatedScopeState extends State<_AuthenticatedScope> {
  final _navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => sl<TodoBloc>()..add(const LoadTodosRequested()),
        ),
        BlocProvider(
          create: (_) => sl<ProfileBloc>()..add(const ProfileLoadRequested()),
        ),
      ],
      // Sends the Android back button to the nested navigator first.
      child: NavigatorPopHandler(
        onPopWithResult: (_) => _navigatorKey.currentState?.maybePop(),
        child: Navigator(
          key: _navigatorKey,
          onGenerateRoute: (_) =>
              MaterialPageRoute(builder: (_) => const HomeShell()),
        ),
      ),
    );
  }
}
