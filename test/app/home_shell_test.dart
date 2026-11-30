import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:todo_app/app/home_shell.dart';
import 'package:todo_app/features/profile/domain/entities/profile.dart';
import 'package:todo_app/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:todo_app/features/todos/domain/entities/todo_enums.dart';
import 'package:todo_app/features/todos/domain/usecases/create_todo_usecase.dart';
import 'package:todo_app/features/todos/domain/usecases/filter_todos_usecase.dart';
import 'package:todo_app/features/todos/domain/usecases/search_todos_usecase.dart';
import 'package:todo_app/features/todos/domain/usecases/update_todo_usecase.dart';
import 'package:todo_app/features/todos/presentation/bloc/todo_bloc.dart';
import 'package:todo_app/features/todos/presentation/bloc/todo_form_bloc.dart';
import 'package:todo_app/injection_container.dart';

import '../helpers/fixtures.dart';

class MockTodoBloc extends MockBloc<TodoEvent, TodoState> implements TodoBloc {}

class MockProfileBloc extends MockBloc<ProfileEvent, ProfileState>
    implements ProfileBloc {}

class MockCreateTodo extends Mock implements CreateTodoUseCase {}

class MockUpdateTodo extends Mock implements UpdateTodoUseCase {}

/// Renders the logged-in UI with fake data to catch layout errors
/// (overflows, missing providers) on phone and desktop sizes.
void main() {
  late MockTodoBloc todoBloc;
  late MockProfileBloc profileBloc;

  final now = DateTime.now();
  final todos = [
    buildTodo(
      id: '1',
      title: 'Prepare presentation slides for Monday',
      description: 'Include Q4 numbers',
      category: TodoCategory.work,
      priority: TodoPriority.high,
      dueDate: DateTime(now.year, now.month, now.day, 23, 59),
      hasDueTime: true,
    ),
    buildTodo(
      id: '2',
      title: 'Buy groceries',
      category: TodoCategory.shopping,
      dueDate: now.add(const Duration(days: 2)),
    ),
    buildTodo(id: '3', title: 'Morning run', isCompleted: true),
    buildTodo(
      id: '4',
      title: 'Pay electricity bill',
      dueDate: now.subtract(const Duration(days: 3)),
    ),
  ];
  final loadedState = TodoState(
    status: TodoListStatus.success,
    todos: todos,
    visibleTodos: todos,
  );

  setUpAll(() {
    registerFallbackValue(const LoadTodosRequested());
    sl
      ..registerFactory(
        () => TodoFormBloc(
          createTodo: MockCreateTodo(),
          updateTodo: MockUpdateTodo(),
        ),
      )
      ..registerLazySingleton(
        () => const FilterTodosUseCase(SearchTodosUseCase()),
      );
  });

  tearDownAll(sl.reset);

  setUp(() {
    todoBloc = MockTodoBloc();
    profileBloc = MockProfileBloc();
    whenListen(
      todoBloc,
      const Stream<TodoState>.empty(),
      initialState: loadedState,
    );
    whenListen(
      profileBloc,
      const Stream<ProfileState>.empty(),
      initialState: ProfileState(
        status: ProfileStatus.success,
        profile: Profile(
          id: 'user-1',
          fullName: 'Jane Doe',
          email: 'jane@example.com',
          createdAt: DateTime(2026, 11, 1),
        ),
      ),
    );
  });

  Future<void> pumpShell(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<TodoBloc>.value(value: todoBloc),
          BlocProvider<ProfileBloc>.value(value: profileBloc),
        ],
        child: const MaterialApp(home: HomeShell()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('phone: dashboard shows greeting, stats and sections', (
    tester,
  ) async {
    await pumpShell(tester, const Size(390, 844));

    // SliverAppBar.large renders its title twice (collapsed + expanded).
    expect(find.textContaining(', Jane'), findsWidgets);
    expect(find.text('Completion'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget); // 1 of 4 done
    expect(find.text('Overdue'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('phone: every tab renders without errors', (tester) async {
    await pumpShell(tester, const Size(390, 844));

    await tester.tap(find.text('Tasks'));
    await tester.pumpAndSettle();
    expect(find.text('All tasks'), findsOneWidget);
    expect(find.text('Buy groceries'), findsWidgets);

    await tester.tap(find.text('Categories').last);
    await tester.pumpAndSettle();
    expect(find.text('Shopping'), findsOneWidget);

    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('jane@example.com'), findsWidgets);
    expect(find.text('Log out'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop: uses a navigation rail and lays out cleanly', (
    tester,
  ) async {
    await pumpShell(tester, const Size(1280, 800));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping a task opens details; completing it sends an event', (
    tester,
  ) async {
    await pumpShell(tester, const Size(390, 844));
    await tester.tap(find.text('Tasks'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buy groceries').first);
    await tester.pumpAndSettle();

    expect(find.text('Task details'), findsOneWidget);
    await tester.tap(find.text('Mark as completed'));
    verify(
      () => todoBloc.add(CompleteTodoRequested(todos[1], isCompleted: true)),
    ).called(1);
  });

  testWidgets('create screen validates an empty title', (tester) async {
    await pumpShell(tester, const Size(390, 844));

    await tester.tap(find.text('New task'));
    await tester.pumpAndSettle();
    expect(find.text('Create task'), findsOneWidget);

    await tester.ensureVisible(find.text('Create task'));
    await tester.tap(find.text('Create task'));
    await tester.pumpAndSettle();

    expect(find.text('Title is required'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard shows a friendly error with retry on failure', (
    tester,
  ) async {
    whenListen(
      todoBloc,
      const Stream<TodoState>.empty(),
      initialState: const TodoState(
        status: TodoListStatus.failure,
        errorMessage: 'No internet connection.',
      ),
    );
    await pumpShell(tester, const Size(390, 844));

    expect(find.text('No internet connection.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    verify(() => todoBloc.add(const LoadTodosRequested())).called(1);
  });
}
