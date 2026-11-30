part of 'todo_bloc.dart';

enum TodoListStatus { initial, loading, success, failure }

class TodoState extends Equatable {
  const TodoState({
    this.status = TodoListStatus.initial,
    this.todos = const [],
    this.visibleTodos = const [],
    this.filter = const TodoFilter(),
    this.errorMessage,
    this.notice,
  });

  final TodoListStatus status;

  /// Every todo of the user (source of truth for the dashboard).
  final List<TodoEntity> todos;

  /// [todos] after search, filters and sorting (what the task list shows).
  final List<TodoEntity> visibleTodos;
  final TodoFilter filter;

  /// Set when loading failed.
  final String? errorMessage;

  /// One-off message for a snackbar (e.g. "Task deleted").
  final TodoNotice? notice;

  /// Loaded successfully but the user has no todos at all.
  bool get isEmpty => status == TodoListStatus.success && todos.isEmpty;

  TodoStatistics statistics(DateTime now) =>
      TodoStatistics.fromTodos(todos, now);

  TodoEntity? findById(String id) {
    for (final todo in todos) {
      if (todo.id == id) return todo;
    }
    return null;
  }

  TodoState copyWith({
    TodoListStatus? status,
    List<TodoEntity>? todos,
    List<TodoEntity>? visibleTodos,
    TodoFilter? filter,
    String? errorMessage,
    TodoNotice? notice,
  }) {
    return TodoState(
      status: status ?? this.status,
      todos: todos ?? this.todos,
      visibleTodos: visibleTodos ?? this.visibleTodos,
      filter: filter ?? this.filter,
      errorMessage: errorMessage,
      notice: notice ?? this.notice,
    );
  }

  @override
  List<Object?> get props => [
    status,
    todos,
    visibleTodos,
    filter,
    errorMessage,
    notice,
  ];
}

/// [id] changes every time, so the same message can be shown twice.
class TodoNotice extends Equatable {
  const TodoNotice(this.id, this.message, {this.isError = false});

  final int id;
  final String message;
  final bool isError;

  @override
  List<Object?> get props => [id, message, isError];
}
