part of 'todo_bloc.dart';

sealed class TodoEvent extends Equatable {
  const TodoEvent();

  @override
  List<Object?> get props => [];
}

/// First load. Also starts listening for realtime changes.
final class LoadTodosRequested extends TodoEvent {
  const LoadTodosRequested();
}

/// Pull-to-refresh: reload without showing the full-screen loader.
/// [completer] completes when the reload is done, so the refresh spinner
/// can stop.
final class RefreshTodosRequested extends TodoEvent {
  const RefreshTodosRequested({this.completer});

  final Completer<void>? completer;
}

/// A todo was created or edited (by TodoFormBloc); put it in the list now
/// instead of waiting for the realtime event.
final class TodoSaved extends TodoEvent {
  const TodoSaved(this.todo);

  final TodoEntity todo;

  @override
  List<Object?> get props => [todo];
}

final class DeleteTodoRequested extends TodoEvent {
  const DeleteTodoRequested(this.todo);

  final TodoEntity todo;

  @override
  List<Object?> get props => [todo];
}

final class CompleteTodoRequested extends TodoEvent {
  const CompleteTodoRequested(this.todo, {required this.isCompleted});

  final TodoEntity todo;
  final bool isCompleted;

  @override
  List<Object?> get props => [todo, isCompleted];
}

final class SearchTodosRequested extends TodoEvent {
  const SearchTodosRequested(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

/// Replace the category/priority/status/sort filter.
final class FilterTodosRequested extends TodoEvent {
  const FilterTodosRequested(this.filter);

  final TodoFilter filter;

  @override
  List<Object?> get props => [filter];
}

/// Internal: the server told us something changed.
final class _RemoteTodosChanged extends TodoEvent {
  const _RemoteTodosChanged();
}
