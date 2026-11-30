import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/constants/env.dart';
import 'core/services/preferences_service.dart';
import 'core/services/supabase_connection_checker.dart';
import 'core/theme/theme_cubit.dart';
import 'features/auth/data/datasources/auth_remote_data_source.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/domain/repositories/auth_repository.dart';
import 'features/auth/domain/usecases/auth_usecases.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/bloc/auth_form_bloc.dart';
import 'features/profile/data/datasources/profile_remote_data_source.dart';
import 'features/profile/data/repositories/profile_repository_impl.dart';
import 'features/profile/domain/repositories/profile_repository.dart';
import 'features/profile/domain/usecases/get_profile_usecase.dart';
import 'features/profile/domain/usecases/update_profile_usecase.dart';
import 'features/profile/presentation/bloc/profile_bloc.dart';
import 'features/todos/data/datasources/todo_remote_data_source.dart';
import 'features/todos/data/repositories/todo_repository_impl.dart';
import 'features/todos/domain/repositories/todo_repository.dart';
import 'features/todos/domain/usecases/complete_todo_usecase.dart';
import 'features/todos/domain/usecases/create_todo_usecase.dart';
import 'features/todos/domain/usecases/delete_todo_usecase.dart';
import 'features/todos/domain/usecases/filter_todos_usecase.dart';
import 'features/todos/domain/usecases/get_todo_by_id_usecase.dart';
import 'features/todos/domain/usecases/get_todos_usecase.dart';
import 'features/todos/domain/usecases/search_todos_usecase.dart';
import 'features/todos/domain/usecases/update_todo_usecase.dart';
import 'features/todos/domain/usecases/watch_todo_changes_usecase.dart';
import 'features/todos/presentation/bloc/todo_bloc.dart';
import 'features/todos/presentation/bloc/todo_form_bloc.dart';

/// Service locator: the single place where objects are created and wired.
/// Widgets ask `sl<T>()` for what they need instead of building it.
///
/// * registerLazySingleton: one shared instance, created on first use
///   (clients, data sources, repositories, use cases are stateless).
/// * registerFactory: a new instance every time (BLoCs, since each screen
///   or session needs its own state, and BLoCs are closed when disposed).
final GetIt sl = GetIt.instance;

Future<void> initDependencies() async {
  // 1. Configuration must be valid before anything talks to the backend.
  Env.validate();

  // 2. Initialize Supabase once. It also restores the saved session from
  //    device storage, which is how "stay logged in" works.
  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabasePublishableKey,
  );

  // 3. External
  sl.registerLazySingleton<SupabaseClient>(() => Supabase.instance.client);
  final prefs = await SharedPreferences.getInstance();
  sl.registerLazySingleton<SharedPreferences>(() => prefs);

  // 4. Core
  sl
    ..registerLazySingleton(() => PreferencesService(sl()))
    ..registerLazySingleton(() => ThemeCubit(sl()))
    ..registerLazySingleton(() => SupabaseConnectionChecker.fromClient(sl()));

  // 5. Features
  _initAuth();
  _initProfile();
  _initTodos();
}

void _initAuth() {
  sl
    // Data
    ..registerLazySingleton<AuthRemoteDataSource>(
      () => AuthRemoteDataSourceImpl(sl()),
    )
    ..registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl()))
    // Domain
    ..registerLazySingleton(() => RegisterUserUseCase(sl()))
    ..registerLazySingleton(() => LoginUserUseCase(sl()))
    ..registerLazySingleton(() => LogoutUserUseCase(sl()))
    ..registerLazySingleton(() => ResetPasswordUseCase(sl()))
    ..registerLazySingleton(() => UpdatePasswordUseCase(sl()))
    ..registerLazySingleton(() => WatchAuthChangesUseCase(sl()))
    // Presentation
    ..registerFactory(() => AuthBloc(watchAuthChanges: sl(), logoutUser: sl()))
    ..registerFactory(
      () => AuthFormBloc(
        loginUser: sl(),
        registerUser: sl(),
        resetPassword: sl(),
        updatePassword: sl(),
      ),
    );
}

void _initProfile() {
  sl
    ..registerLazySingleton<ProfileRemoteDataSource>(
      () => ProfileRemoteDataSourceImpl(sl()),
    )
    ..registerLazySingleton<ProfileRepository>(
      () => ProfileRepositoryImpl(sl()),
    )
    ..registerLazySingleton(() => GetProfileUseCase(sl()))
    ..registerLazySingleton(() => UpdateProfileUseCase(sl()))
    ..registerFactory(() => ProfileBloc(getProfile: sl(), updateProfile: sl()));
}

void _initTodos() {
  sl
    // Data
    ..registerLazySingleton<TodoRemoteDataSource>(
      () => TodoRemoteDataSourceImpl(sl()),
    )
    ..registerLazySingleton<TodoRepository>(() => TodoRepositoryImpl(sl()))
    // Domain
    ..registerLazySingleton(() => CreateTodoUseCase(sl()))
    ..registerLazySingleton(() => GetTodosUseCase(sl()))
    ..registerLazySingleton(() => GetTodoByIdUseCase(sl()))
    ..registerLazySingleton(() => UpdateTodoUseCase(sl()))
    ..registerLazySingleton(() => DeleteTodoUseCase(sl()))
    ..registerLazySingleton(() => CompleteTodoUseCase(sl()))
    ..registerLazySingleton(() => WatchTodoChangesUseCase(sl()))
    ..registerLazySingleton(() => const SearchTodosUseCase())
    ..registerLazySingleton(() => FilterTodosUseCase(sl()))
    // Presentation
    ..registerFactory(
      () => TodoBloc(
        getTodos: sl(),
        deleteTodo: sl(),
        completeTodo: sl(),
        filterTodos: sl(),
        watchTodoChanges: sl(),
      ),
    )
    ..registerFactory(() => TodoFormBloc(createTodo: sl(), updateTodo: sl()));
}
