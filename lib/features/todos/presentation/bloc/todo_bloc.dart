import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/usecases/usecase.dart';
import '../../domain/entities/todo_entity.dart';
import '../../domain/entities/todo_filter.dart';
import '../../domain/entities/todo_statistics.dart';
import '../../domain/usecases/complete_todo_usecase.dart';
import '../../domain/usecases/delete_todo_usecase.dart';
import '../../domain/usecases/filter_todos_usecase.dart';
import '../../domain/usecases/get_todos_usecase.dart';
import '../../domain/usecases/watch_todo_changes_usecase.dart';

part 'todo_event.dart';
part 'todo_state.dart';

/// Owns the user's todo list: loading, filtering, completing, deleting and
/// keeping it in sync with the server through Supabase Realtime.
///
/// Created when the user logs in and closed when they log out, which also
/// cancels the realtime subscription.
class TodoBloc extends Bloc<TodoEvent, TodoState> {
  TodoBloc({
    required this._getTodos,
    required this._deleteTodo,
    required this._completeTodo,
    required this._filterTodos,
    required this._watchTodoChanges,
    this._realtimeDebounce = const Duration(milliseconds: 400),
  }) : super(const TodoState()) {
    on<LoadTodosRequested>(_onLoad);
    on<RefreshTodosRequested>(_onRefresh);
    on<_RemoteTodosChanged>(_onRefresh);
    on<TodoSaved>(_onTodoSaved);
    on<DeleteTodoRequested>(_onDelete);
    on<CompleteTodoRequested>(_onComplete);
    on<SearchTodosRequested>(_onSearch);
    on<FilterTodosRequested>(_onFilter);
  }

  final GetTodosUseCase _getTodos;
  final DeleteTodoUseCase _deleteTodo;
  final CompleteTodoUseCase _completeTodo;
  final FilterTodosUseCase _filterTodos;
  final WatchTodoChangesUseCase _watchTodoChanges;
  final Duration _realtimeDebounce;

  StreamSubscription<void>? _realtimeSubscription;
  Timer? _debounce;
  int _noticeCounter = 0;

  Future<void> _onLoad(
    LoadTodosRequested event,
    Emitter<TodoState> emit,
  ) async {
    emit(state.copyWith(status: TodoListStatus.loading));
    final result = await _getTodos(const NoParams());
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: TodoListStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (todos) => emit(_withTodos(todos, status: TodoListStatus.success)),
    );

    // Several changes can arrive at once (e.g. bulk edits on another device),
    // so wait a moment and reload only once.
    _realtimeSubscription ??= _watchTodoChanges().listen((_) {
      _debounce?.cancel();
      _debounce = Timer(_realtimeDebounce, () {
        if (!isClosed) add(const _RemoteTodosChanged());
      });
    });
  }

  /// Silent reload (pull-to-refresh and realtime): keep showing the current
  /// list while fetching, and keep it if the fetch fails.
  Future<void> _onRefresh(TodoEvent event, Emitter<TodoState> emit) async {
    final result = await _getTodos(const NoParams());
    result.fold((failure) {
      if (event is RefreshTodosRequested) {
        emit(state.copyWith(notice: _notice(failure.message, isError: true)));
      }
    }, (todos) => emit(_withTodos(todos, status: TodoListStatus.success)));
    if (event is RefreshTodosRequested) event.completer?.complete();
  }

  void _onTodoSaved(TodoSaved event, Emitter<TodoState> emit) {
    final exists = state.todos.any((t) => t.id == event.todo.id);
    final todos = exists
        ? [
            for (final t in state.todos)
              if (t.id == event.todo.id) event.todo else t,
          ]
        : [event.todo, ...state.todos];
    emit(_withTodos(todos, status: TodoListStatus.success));
  }

  /// Optimistic delete: remove immediately, put it back if the server fails.
  Future<void> _onDelete(
    DeleteTodoRequested event,
    Emitter<TodoState> emit,
  ) async {
    final previous = state.todos;
    emit(_withTodos(previous.where((t) => t.id != event.todo.id).toList()));

    final result = await _deleteTodo(event.todo.id);
    result.fold(
      (failure) => emit(
        _withTodos(
          previous,
        ).copyWith(notice: _notice(failure.message, isError: true)),
      ),
      (_) => emit(state.copyWith(notice: _notice('Task deleted'))),
    );
  }

  /// Optimistic toggle: flip the checkbox now, revert on failure.
  Future<void> _onComplete(
    CompleteTodoRequested event,
    Emitter<TodoState> emit,
  ) async {
    final previous = state.todos;
    emit(
      _withTodos(_replace(event.todo.copyWith(isCompleted: event.isCompleted))),
    );

    final result = await _completeTodo(
      CompleteTodoParams(id: event.todo.id, isCompleted: event.isCompleted),
    );
    result.fold(
      (failure) => emit(
        _withTodos(
          previous,
        ).copyWith(notice: _notice(failure.message, isError: true)),
      ),
      (saved) => emit(_withTodos(_replace(saved))),
    );
  }

  void _onSearch(SearchTodosRequested event, Emitter<TodoState> emit) {
    emit(_withFilter(state.filter.copyWith(query: event.query)));
  }

  void _onFilter(FilterTodosRequested event, Emitter<TodoState> emit) {
    emit(_withFilter(event.filter));
  }

  // ---------------------------------------------------------------- helpers

  List<TodoEntity> _replace(TodoEntity updated) => [
    for (final t in state.todos)
      if (t.id == updated.id) updated else t,
  ];

  TodoState _withTodos(List<TodoEntity> todos, {TodoListStatus? status}) {
    return state.copyWith(
      status: status,
      todos: todos,
      visibleTodos: _filterTodos(todos, state.filter),
    );
  }

  TodoState _withFilter(TodoFilter filter) {
    return state.copyWith(
      filter: filter,
      visibleTodos: _filterTodos(state.todos, filter),
    );
  }

  TodoNotice _notice(String message, {bool isError = false}) =>
      TodoNotice(++_noticeCounter, message, isError: isError);

  @override
  Future<void> close() async {
    _debounce?.cancel();
    await _realtimeSubscription?.cancel();
    return super.close();
  }
}
