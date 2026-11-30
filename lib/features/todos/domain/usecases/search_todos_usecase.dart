import '../entities/todo_entity.dart';

/// Case-insensitive search in title and description.
///
/// Runs in memory: a user's own task list is small, and searching locally
/// keeps results instant and works on whatever is already loaded.
class SearchTodosUseCase {
  const SearchTodosUseCase();

  List<TodoEntity> call(List<TodoEntity> todos, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return todos;
    return todos.where((todo) {
      return todo.title.toLowerCase().contains(q) ||
          (todo.description?.toLowerCase().contains(q) ?? false);
    }).toList();
  }
}
