import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:todo_app/core/errors/failures.dart';
import 'package:todo_app/core/usecases/usecase.dart';
import 'package:todo_app/core/utils/result.dart';
import 'package:todo_app/features/todos/domain/entities/todo_enums.dart';
import 'package:todo_app/features/todos/domain/entities/todo_filter.dart';
import 'package:todo_app/features/todos/domain/entities/todo_input.dart';
import 'package:todo_app/features/todos/domain/repositories/todo_repository.dart';
import 'package:todo_app/features/todos/domain/usecases/complete_todo_usecase.dart';
import 'package:todo_app/features/todos/domain/usecases/create_todo_usecase.dart';
import 'package:todo_app/features/todos/domain/usecases/delete_todo_usecase.dart';
import 'package:todo_app/features/todos/domain/usecases/filter_todos_usecase.dart';
import 'package:todo_app/features/todos/domain/usecases/get_todo_by_id_usecase.dart';
import 'package:todo_app/features/todos/domain/usecases/get_todos_usecase.dart';
import 'package:todo_app/features/todos/domain/usecases/search_todos_usecase.dart';
import 'package:todo_app/features/todos/domain/usecases/update_todo_usecase.dart';

import '../../../../helpers/fixtures.dart';

class MockTodoRepository extends Mock implements TodoRepository {}

void main() {
  late MockTodoRepository repository;

  setUpAll(() => registerFallbackValue(const TodoInput(title: 'fallback')));

  setUp(() => repository = MockTodoRepository());

  group('CreateTodoUseCase', () {
    test('saves a normalized input', () async {
      final saved = buildTodo(title: 'Read');
      when(
        () => repository.createTodo(any()),
      ).thenAnswer((_) async => Ok(saved));

      final result = await CreateTodoUseCase(repository)(
        const TodoInput(title: '  Read  '),
      );

      expect((result as Ok).value, saved);
      verify(
        () => repository.createTodo(const TodoInput(title: 'Read')),
      ).called(1);
    });

    test('returns ValidationFailure and never calls the repository for an '
        'empty title', () async {
      final result = await CreateTodoUseCase(repository)(
        const TodoInput(title: '   '),
      );

      expect((result as Err).failure, isA<ValidationFailure>());
      verifyNever(() => repository.createTodo(any()));
    });
  });

  group('UpdateTodoUseCase', () {
    test('validates before saving', () async {
      final result = await UpdateTodoUseCase(repository)(
        const UpdateTodoParams(
          id: '1',
          input: TodoInput(title: ''),
        ),
      );

      expect((result as Err).failure, isA<ValidationFailure>());
      verifyNever(() => repository.updateTodo(any(), any()));
    });

    test('passes id and normalized input to the repository', () async {
      final saved = buildTodo();
      when(
        () => repository.updateTodo(any(), any()),
      ).thenAnswer((_) async => Ok(saved));

      await UpdateTodoUseCase(repository)(
        const UpdateTodoParams(
          id: '1',
          input: TodoInput(title: ' New '),
        ),
      );

      verify(
        () => repository.updateTodo('1', const TodoInput(title: 'New')),
      ).called(1);
    });
  });

  group('simple delegating use cases', () {
    test('GetTodosUseCase returns the repository result', () async {
      final todos = [buildTodo()];
      when(() => repository.getTodos()).thenAnswer((_) async => Ok(todos));

      final result = await GetTodosUseCase(repository)(const NoParams());

      expect((result as Ok).value, todos);
    });

    test('GetTodoByIdUseCase forwards failures', () async {
      when(
        () => repository.getTodoById('x'),
      ).thenAnswer((_) async => const Err(NotFoundFailure()));

      final result = await GetTodoByIdUseCase(repository)('x');

      expect((result as Err).failure, const NotFoundFailure());
    });

    test('CompleteTodoUseCase sets the completion flag', () async {
      when(
        () => repository.setCompleted('1', isCompleted: true),
      ).thenAnswer((_) async => Ok(buildTodo(isCompleted: true)));

      await CompleteTodoUseCase(repository)(
        const CompleteTodoParams(id: '1', isCompleted: true),
      );

      verify(() => repository.setCompleted('1', isCompleted: true)).called(1);
    });

    test('DeleteTodoUseCase deletes by id', () async {
      when(
        () => repository.deleteTodo('1'),
      ).thenAnswer((_) async => const Ok(null));

      final result = await DeleteTodoUseCase(repository)('1');

      expect(result.isOk, isTrue);
    });
  });

  group('SearchTodosUseCase', () {
    const search = SearchTodosUseCase();
    final todos = [
      buildTodo(id: '1', title: 'Buy MILK'),
      buildTodo(id: '2', title: 'Call mom', description: 'about the milkshake'),
      buildTodo(id: '3', title: 'Gym'),
    ];

    test('matches title and description, case-insensitively', () {
      expect(search(todos, 'milk').map((t) => t.id), ['1', '2']);
    });

    test('returns everything for a blank query', () {
      expect(search(todos, '   '), todos);
    });
  });

  group('FilterTodosUseCase', () {
    const filter = FilterTodosUseCase(SearchTodosUseCase());
    final todos = [
      buildTodo(
        id: 'old-work',
        category: TodoCategory.work,
        priority: TodoPriority.high,
        createdAt: DateTime(2026, 11, 1),
        dueDate: DateTime(2026, 12, 10),
      ),
      buildTodo(
        id: 'new-personal-done',
        isCompleted: true,
        createdAt: DateTime(2026, 11, 20),
      ),
      buildTodo(
        id: 'mid-overdue',
        createdAt: DateTime(2026, 11, 10),
        dueDate: DateTime(2026, 11, 28),
      ),
    ];

    List<String> ids(TodoFilter f) =>
        filter(todos, f, now: testNow).map((t) => t.id).toList();

    test('newest first by default', () {
      expect(ids(const TodoFilter()), [
        'new-personal-done',
        'mid-overdue',
        'old-work',
      ]);
    });

    test('oldest first', () {
      expect(ids(const TodoFilter(sort: TodoSort.oldest)).first, 'old-work');
    });

    test('due date: earliest deadline first, no date last', () {
      expect(ids(const TodoFilter(sort: TodoSort.dueDate)), [
        'mid-overdue',
        'old-work',
        'new-personal-done',
      ]);
    });

    test('filters by category and priority', () {
      expect(ids(const TodoFilter(category: TodoCategory.work)), ['old-work']);
      expect(ids(const TodoFilter(priority: TodoPriority.high)), ['old-work']);
    });

    test('filters by status', () {
      expect(ids(const TodoFilter(status: TodoStatusFilter.completed)), [
        'new-personal-done',
      ]);
      expect(ids(const TodoFilter(status: TodoStatusFilter.pending)).length, 2);
      expect(ids(const TodoFilter(status: TodoStatusFilter.overdue)), [
        'mid-overdue',
      ]);
    });
  });
}
