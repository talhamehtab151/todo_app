import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/todo_model.dart';

/// The only place in the todos feature that talks to Supabase.
/// Throws Supabase exceptions; the repository converts them to Failures.
abstract interface class TodoRemoteDataSource {
  Future<List<TodoModel>> fetchTodos();

  Future<TodoModel> fetchTodoById(String id);

  Future<TodoModel> insertTodo(Map<String, dynamic> data);

  Future<TodoModel> updateTodo(String id, Map<String, dynamic> data);

  Future<void> deleteTodo(String id);

  Stream<void> watchChanges();
}

class TodoRemoteDataSourceImpl implements TodoRemoteDataSource {
  const TodoRemoteDataSourceImpl(this._client);

  final SupabaseClient _client;

  static const String _table = 'todos';

  // There is no `.eq('user_id', ...)` filter on these queries. Row Level
  // Security adds "where user_id = auth.uid()" on the server automatically.

  @override
  Future<List<TodoModel>> fetchTodos() async {
    final rows = await _client
        .from(_table)
        .select(TodoModel.columns)
        .order('created_at', ascending: false);
    return rows.map(TodoModel.fromJson).toList();
  }

  @override
  Future<TodoModel> fetchTodoById(String id) async {
    final row = await _client
        .from(_table)
        .select(TodoModel.columns)
        .eq('id', id)
        .single();
    return TodoModel.fromJson(row);
  }

  @override
  Future<TodoModel> insertTodo(Map<String, dynamic> data) async {
    final row = await _client
        .from(_table)
        .insert(data)
        .select(TodoModel.columns)
        .single();
    return TodoModel.fromJson(row);
  }

  @override
  Future<TodoModel> updateTodo(String id, Map<String, dynamic> data) async {
    final row = await _client
        .from(_table)
        .update(data)
        .eq('id', id)
        .select(TodoModel.columns)
        .single();
    return TodoModel.fromJson(row);
  }

  @override
  Future<void> deleteTodo(String id) async {
    final deleted = await _client
        .from(_table)
        .delete()
        .eq('id', id)
        .select('id');
    // RLS makes a delete of someone else's row silently match 0 rows.
    if (deleted.isEmpty) {
      throw const PostgrestException(
        message: 'Todo not found',
        code: 'PGRST116',
      );
    }
  }

  @override
  Stream<void> watchChanges() {
    RealtimeChannel? channel;
    late final StreamController<void> controller;

    controller = StreamController<void>(
      onListen: () {
        channel = _client
            .channel('todos-changes-${DateTime.now().microsecondsSinceEpoch}')
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: _table,
              callback: (_) {
                if (!controller.isClosed) controller.add(null);
              },
            )
            .subscribe((status, error) {
              if (error != null && !controller.isClosed) {
                controller.addError(error);
              }
            });
      },
      // Called when the listener cancels (e.g. TodoBloc closes on logout):
      // unsubscribe so we don't leak open WebSocket channels.
      onCancel: () async {
        final current = channel;
        if (current != null) await _client.removeChannel(current);
      },
    );
    return controller.stream;
  }
}
