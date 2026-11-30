import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:todo_app/core/errors/failures.dart';
import 'package:todo_app/core/utils/result.dart';
import 'package:todo_app/features/todos/data/datasources/todo_remote_data_source.dart';
import 'package:todo_app/features/todos/data/models/todo_model.dart';
import 'package:todo_app/features/todos/data/repositories/todo_repository_impl.dart';
import 'package:todo_app/features/todos/domain/entities/todo_enums.dart';
import 'package:todo_app/features/todos/domain/entities/todo_input.dart';

class MockTodoRemoteDataSource extends Mock implements TodoRemoteDataSource {}

void main() {
  late MockTodoRemoteDataSource remote;
  late TodoRepositoryImpl repository;

  final model = TodoModel(
    id: '1',
    userId: 'user-1',
    title: 'Test',
    category: TodoCategory.personal,
    priority: TodoPriority.medium,
    isCompleted: false,
    createdAt: DateTime(2026, 12, 1),
    updatedAt: DateTime(2026, 12, 1),
  );

  setUp(() {
    remote = MockTodoRemoteDataSource();
    repository = TodoRepositoryImpl(remote);
  });

  test('getTodos returns the data source list on success', () async {
    when(() => remote.fetchTodos()).thenAnswer((_) async => [model]);

    final result = await repository.getTodos();

    expect((result as Ok).value, [model]);
  });

  test('createTodo sends the input as JSON', () async {
    when(() => remote.insertTodo(any())).thenAnswer((_) async => model);
    const input = TodoInput(title: 'Test', category: TodoCategory.work);

    await repository.createTodo(input);

    verify(() => remote.insertTodo(TodoModel.inputToJson(input))).called(1);
  });

  test('setCompleted only updates is_completed', () async {
    when(() => remote.updateTodo(any(), any())).thenAnswer((_) async => model);

    await repository.setCompleted('1', isCompleted: true);

    verify(() => remote.updateTodo('1', {'is_completed': true})).called(1);
  });

  group('maps exceptions to failures', () {
    Future<Failure> failureFor(Object error) async {
      when(() => remote.fetchTodos()).thenThrow(error);
      final result = await repository.getTodos();
      return (result as Err).failure;
    }

    test('RLS violation → PermissionFailure', () async {
      expect(
        await failureFor(
          const PostgrestException(message: 'denied', code: '42501'),
        ),
        isA<PermissionFailure>(),
      );
    });

    test('no rows → NotFoundFailure', () async {
      expect(
        await failureFor(
          const PostgrestException(message: 'none', code: 'PGRST116'),
        ),
        isA<NotFoundFailure>(),
      );
    });

    test('check constraint → ValidationFailure', () async {
      expect(
        await failureFor(
          const PostgrestException(message: 'check', code: '23514'),
        ),
        isA<ValidationFailure>(),
      );
    });

    test('unknown database error → ServerFailure', () async {
      expect(
        await failureFor(
          const PostgrestException(message: 'boom', code: 'XX000'),
        ),
        isA<ServerFailure>(),
      );
    });

    test('network error → NetworkFailure', () async {
      expect(
        await failureFor(Exception('SocketException: Failed host lookup')),
        isA<NetworkFailure>(),
      );
    });

    test('raw technical messages never reach the user', () async {
      final failure = await failureFor(
        const PostgrestException(message: 'relation "x" secret', code: 'XX000'),
      );
      expect(failure.message, isNot(contains('secret')));
    });
  });
}
