import 'dart:developer' as developer;

import '../../../../core/errors/error_mapper.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/todo_entity.dart';
import '../../domain/entities/todo_input.dart';
import '../../domain/repositories/todo_repository.dart';
import '../datasources/todo_remote_data_source.dart';
import '../models/todo_model.dart';

class TodoRepositoryImpl implements TodoRepository {
  const TodoRepositoryImpl(this._remote);

  final TodoRemoteDataSource _remote;

  @override
  Future<Result<List<TodoEntity>>> getTodos() =>
      ErrorMapper.guard(_remote.fetchTodos);

  @override
  Future<Result<TodoEntity>> getTodoById(String id) =>
      ErrorMapper.guard(() => _remote.fetchTodoById(id));

  @override
  Future<Result<TodoEntity>> createTodo(TodoInput input) =>
      ErrorMapper.guard(() => _remote.insertTodo(TodoModel.inputToJson(input)));

  @override
  Future<Result<TodoEntity>> updateTodo(String id, TodoInput input) =>
      ErrorMapper.guard(
        () => _remote.updateTodo(id, TodoModel.inputToJson(input)),
      );

  @override
  Future<Result<TodoEntity>> setCompleted(
    String id, {
    required bool isCompleted,
  }) => ErrorMapper.guard(
    () => _remote.updateTodo(id, {'is_completed': isCompleted}),
  );

  @override
  Future<Result<void>> deleteTodo(String id) =>
      ErrorMapper.guard(() => _remote.deleteTodo(id));

  @override
  Stream<void> watchChanges() {
    return _remote.watchChanges().handleError((
      Object error,
      StackTrace stackTrace,
    ) {
      // A realtime hiccup should not break the list: the data is still
      // loaded, and pull-to-refresh still works. Log it for debugging.
      developer.log(
        'Realtime subscription error',
        name: 'TodoRepository',
        error: error,
        stackTrace: stackTrace,
      );
    });
  }
}
