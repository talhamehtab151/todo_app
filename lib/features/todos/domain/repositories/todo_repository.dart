import '../../../../core/utils/result.dart';
import '../entities/todo_entity.dart';
import '../entities/todo_input.dart';

/// Contract for storing todos. Implemented by TodoRepositoryImpl (Supabase).
abstract interface class TodoRepository {
  /// All todos of the signed-in user, newest first.
  Future<Result<List<TodoEntity>>> getTodos();

  Future<Result<TodoEntity>> getTodoById(String id);

  Future<Result<TodoEntity>> createTodo(TodoInput input);

  Future<Result<TodoEntity>> updateTodo(String id, TodoInput input);

  Future<Result<TodoEntity>> setCompleted(
    String id, {
    required bool isCompleted,
  });

  Future<Result<void>> deleteTodo(String id);

  /// Emits whenever a todo of this user changes on the server (from any
  /// device). Cancel the subscription to stop listening.
  Stream<void> watchChanges();
}
