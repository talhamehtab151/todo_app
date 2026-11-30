import '../entities/todo_entity.dart';
import '../entities/todo_filter.dart';
import 'search_todos_usecase.dart';

/// Applies search, category, priority and status filters, then sorting.
class FilterTodosUseCase {
  const FilterTodosUseCase(this._search);

  final SearchTodosUseCase _search;

  List<TodoEntity> call(
    List<TodoEntity> todos,
    TodoFilter filter, {
    DateTime? now,
  }) {
    final at = now ?? DateTime.now();

    final result = _search(todos, filter.query).where((todo) {
      if (filter.category != null && todo.category != filter.category) {
        return false;
      }
      if (filter.priority != null && todo.priority != filter.priority) {
        return false;
      }
      return switch (filter.status) {
        TodoStatusFilter.all => true,
        TodoStatusFilter.pending => !todo.isCompleted,
        TodoStatusFilter.completed => todo.isCompleted,
        TodoStatusFilter.overdue => todo.isOverdue(at),
      };
    }).toList();

    result.sort(switch (filter.sort) {
      TodoSort.newest => (a, b) => b.createdAt.compareTo(a.createdAt),
      TodoSort.oldest => (a, b) => a.createdAt.compareTo(b.createdAt),
      TodoSort.dueDate => _byDeadline,
    });
    return result;
  }

  /// Earliest deadline first; tasks without a due date go last.
  static int _byDeadline(TodoEntity a, TodoEntity b) {
    final da = a.deadline;
    final db = b.deadline;
    if (da == null && db == null) return b.createdAt.compareTo(a.createdAt);
    if (da == null) return 1;
    if (db == null) return -1;
    return da.compareTo(db);
  }
}
