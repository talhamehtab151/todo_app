import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:todo_app/core/errors/failures.dart';
import 'package:todo_app/core/usecases/usecase.dart';
import 'package:todo_app/core/utils/result.dart';
import 'package:todo_app/features/todos/domain/entities/todo_filter.dart';
import 'package:todo_app/features/todos/domain/usecases/complete_todo_usecase.dart';
import 'package:todo_app/features/todos/domain/usecases/delete_todo_usecase.dart';
import 'package:todo_app/features/todos/domain/usecases/filter_todos_usecase.dart';
import 'package:todo_app/features/todos/domain/usecases/get_todos_usecase.dart';
import 'package:todo_app/features/todos/domain/usecases/search_todos_usecase.dart';
import 'package:todo_app/features/todos/domain/usecases/watch_todo_changes_usecase.dart';
import 'package:todo_app/features/todos/presentation/bloc/todo_bloc.dart';

import '../../../../helpers/fixtures.dart';

class MockGetTodos extends Mock implements GetTodosUseCase {}

class MockDeleteTodo extends Mock implements DeleteTodoUseCase {}

class MockCompleteTodo extends Mock implements CompleteTodoUseCase {}

class MockWatchTodoChanges extends Mock implements WatchTodoChangesUseCase {}

void main() {
  late MockGetTodos getTodos;
  late MockDeleteTodo deleteTodo;
  late MockCompleteTodo completeTodo;
  late MockWatchTodoChanges watchChanges;
  late StreamController<void> realtime;

  final milk = buildTodo(id: '1', title: 'Buy milk');
  final gym = buildTodo(
    id: '2',
    title: 'Gym',
    createdAt: DateTime(2026, 11, 1),
  );

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(const CompleteTodoParams(id: '', isCompleted: false));
  });

  setUp(() {
    getTodos = MockGetTodos();
    deleteTodo = MockDeleteTodo();
    completeTodo = MockCompleteTodo();
    watchChanges = MockWatchTodoChanges();
    realtime = StreamController<void>.broadcast();
    when(() => watchChanges()).thenAnswer((_) => realtime.stream);
  });

  tearDown(() => realtime.close());

  TodoBloc buildBloc() => TodoBloc(
    getTodos: getTodos,
    deleteTodo: deleteTodo,
    completeTodo: completeTodo,
    filterTodos: const FilterTodosUseCase(SearchTodosUseCase()),
    watchTodoChanges: watchChanges,
    realtimeDebounce: Duration.zero,
  );

  /// A loaded state with [milk] and [gym].
  TodoState loaded() => TodoState(
    status: TodoListStatus.success,
    todos: [milk, gym],
    visibleTodos: [milk, gym],
  );

  test('initial state is TodoListStatus.initial with no todos', () {
    final bloc = buildBloc();
    expect(bloc.state, const TodoState());
    bloc.close();
  });

  group('LoadTodosRequested', () {
    blocTest<TodoBloc, TodoState>(
      'emits loading, then success with the todos',
      setUp: () =>
          when(() => getTodos(any())).thenAnswer((_) async => Ok([milk, gym])),
      build: buildBloc,
      act: (bloc) => bloc.add(const LoadTodosRequested()),
      expect: () => [const TodoState(status: TodoListStatus.loading), loaded()],
    );

    blocTest<TodoBloc, TodoState>(
      'emits success with isEmpty when the user has no todos',
      setUp: () =>
          when(() => getTodos(any())).thenAnswer((_) async => const Ok([])),
      build: buildBloc,
      act: (bloc) => bloc.add(const LoadTodosRequested()),
      verify: (bloc) => expect(bloc.state.isEmpty, isTrue),
    );

    blocTest<TodoBloc, TodoState>(
      'emits failure with a message when loading fails',
      setUp: () => when(
        () => getTodos(any()),
      ).thenAnswer((_) async => const Err(NetworkFailure())),
      build: buildBloc,
      act: (bloc) => bloc.add(const LoadTodosRequested()),
      expect: () => [
        const TodoState(status: TodoListStatus.loading),
        TodoState(
          status: TodoListStatus.failure,
          errorMessage: const NetworkFailure().message,
        ),
      ],
    );

    blocTest<TodoBloc, TodoState>(
      'reloads when a realtime change arrives',
      setUp: () {
        var calls = 0;
        when(
          () => getTodos(any()),
        ).thenAnswer((_) async => Ok(calls++ == 0 ? [milk] : [milk, gym]));
      },
      build: buildBloc,
      act: (bloc) async {
        bloc.add(const LoadTodosRequested());
        await Future<void>.delayed(Duration.zero);
        realtime.add(null);
        await Future<void>.delayed(const Duration(milliseconds: 10));
      },
      verify: (bloc) {
        expect(bloc.state.todos, [milk, gym]);
        verify(() => getTodos(any())).called(2);
      },
    );
  });

  group('DeleteTodoRequested', () {
    blocTest<TodoBloc, TodoState>(
      'removes the todo immediately and confirms on success',
      setUp: () =>
          when(() => deleteTodo('1')).thenAnswer((_) async => const Ok(null)),
      build: buildBloc,
      seed: loaded,
      act: (bloc) => bloc.add(DeleteTodoRequested(milk)),
      expect: () => [
        TodoState(
          status: TodoListStatus.success,
          todos: [gym],
          visibleTodos: [gym],
        ),
        TodoState(
          status: TodoListStatus.success,
          todos: [gym],
          visibleTodos: [gym],
          notice: const TodoNotice(1, 'Task deleted'),
        ),
      ],
    );

    blocTest<TodoBloc, TodoState>(
      'puts the todo back and shows an error when deletion fails',
      setUp: () => when(
        () => deleteTodo('1'),
      ).thenAnswer((_) async => const Err(PermissionFailure())),
      build: buildBloc,
      seed: loaded,
      act: (bloc) => bloc.add(DeleteTodoRequested(milk)),
      verify: (bloc) {
        expect(bloc.state.todos, [milk, gym]);
        expect(bloc.state.notice?.isError, isTrue);
      },
    );
  });

  group('CompleteTodoRequested', () {
    final completedMilk = milk.copyWith(isCompleted: true);

    blocTest<TodoBloc, TodoState>(
      'marks the todo completed optimistically, then keeps the saved version',
      setUp: () => when(
        () => completeTodo(any()),
      ).thenAnswer((_) async => Ok(completedMilk)),
      build: buildBloc,
      seed: loaded,
      act: (bloc) => bloc.add(CompleteTodoRequested(milk, isCompleted: true)),
      expect: () => [
        TodoState(
          status: TodoListStatus.success,
          todos: [completedMilk, gym],
          visibleTodos: [completedMilk, gym],
        ),
      ],
      verify: (_) => verify(
        () =>
            completeTodo(const CompleteTodoParams(id: '1', isCompleted: true)),
      ).called(1),
    );

    blocTest<TodoBloc, TodoState>(
      'reverts and reports an error when the update fails',
      setUp: () => when(
        () => completeTodo(any()),
      ).thenAnswer((_) async => const Err(NetworkFailure())),
      build: buildBloc,
      seed: loaded,
      act: (bloc) => bloc.add(CompleteTodoRequested(milk, isCompleted: true)),
      verify: (bloc) {
        expect(bloc.state.todos.first.isCompleted, isFalse);
        expect(bloc.state.notice?.message, const NetworkFailure().message);
      },
    );
  });

  group('TodoSaved', () {
    final created = buildTodo(id: '3', title: 'New one');

    blocTest<TodoBloc, TodoState>(
      'adds a newly created todo to the top',
      build: buildBloc,
      seed: loaded,
      act: (bloc) => bloc.add(TodoSaved(created)),
      verify: (bloc) => expect(bloc.state.todos.first, created),
    );

    blocTest<TodoBloc, TodoState>(
      'replaces an edited todo in place',
      build: buildBloc,
      seed: loaded,
      act: (bloc) => bloc.add(TodoSaved(milk.copyWith(title: 'Buy oat milk'))),
      verify: (bloc) {
        expect(bloc.state.todos.length, 2);
        expect(bloc.state.todos.first.title, 'Buy oat milk');
      },
    );
  });

  group('search and filters', () {
    blocTest<TodoBloc, TodoState>(
      'SearchTodosRequested narrows the visible todos',
      build: buildBloc,
      seed: loaded,
      act: (bloc) => bloc.add(const SearchTodosRequested('gym')),
      verify: (bloc) {
        expect(bloc.state.visibleTodos, [gym]);
        expect(bloc.state.todos.length, 2, reason: 'source list untouched');
      },
    );

    blocTest<TodoBloc, TodoState>(
      'FilterTodosRequested applies status and sort',
      build: buildBloc,
      seed: () => TodoState(
        status: TodoListStatus.success,
        todos: [milk, gym.copyWith(isCompleted: true)],
        visibleTodos: [milk, gym.copyWith(isCompleted: true)],
      ),
      act: (bloc) => bloc.add(
        const FilterTodosRequested(
          TodoFilter(status: TodoStatusFilter.completed),
        ),
      ),
      verify: (bloc) => expect(bloc.state.visibleTodos.map((t) => t.id), ['2']),
    );
  });
}
