// Backend integration tests: real Supabase, real RLS.
//
// ⚠️ Run these ONLY against a dedicated TEST Supabase project, never production.
//
// Setup (once):
//   1. Create a separate Supabase project, e.g. "todo-app-test".
//   2. Apply the migrations to it:  npx supabase db push  (linked to that project)
//   3. Create two confirmed users in Dashboard → Authentication → Add user
//      (tick "Auto Confirm User").
//   4. Copy config/test.example.json to config/test.json and fill it in.
//
// Run:
//   flutter test test_integration --dart-define-from-file=config/test.json
//
// Without config the tests are skipped, so `flutter test` stays offline.

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:todo_app/core/errors/failures.dart';
import 'package:todo_app/core/utils/result.dart';
import 'package:todo_app/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:todo_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:todo_app/features/todos/data/datasources/todo_remote_data_source.dart';
import 'package:todo_app/features/todos/data/repositories/todo_repository_impl.dart';
import 'package:todo_app/features/todos/domain/entities/todo_entity.dart';
import 'package:todo_app/features/todos/domain/entities/todo_enums.dart';
import 'package:todo_app/features/todos/domain/entities/todo_input.dart';

const _url = String.fromEnvironment('TEST_SUPABASE_URL');
const _key = String.fromEnvironment('TEST_SUPABASE_PUBLISHABLE_KEY');
const _emailA = String.fromEnvironment('TEST_USER_A_EMAIL');
const _passwordA = String.fromEnvironment('TEST_USER_A_PASSWORD');
const _emailB = String.fromEnvironment('TEST_USER_B_EMAIL');
const _passwordB = String.fromEnvironment('TEST_USER_B_PASSWORD');

final bool _configured = [
  _url,
  _key,
  _emailA,
  _passwordA,
  _emailB,
  _passwordB,
].every((v) => v.isNotEmpty);

SupabaseClient _newClient() => SupabaseClient(
  _url,
  _key,
  authOptions: const AuthClientOptions(autoRefreshToken: false),
);

T _ok<T>(Result<T> result) => switch (result) {
  Ok(:final value) => value,
  Err(:final failure) => fail(
    'Expected Ok, got ${failure.runtimeType}: '
    '${failure.message}',
  ),
};

void main() {
  final skip = _configured
      ? false
      : 'Set config/test.json to run backend integration tests';

  late SupabaseClient clientA;
  late SupabaseClient clientB;
  late TodoRepositoryImpl todosA;
  late TodoRepositoryImpl todosB;
  final createdIds = <String>[];

  setUpAll(() async {
    if (!_configured) return;
    clientA = _newClient();
    clientB = _newClient();
    await clientA.auth.signInWithPassword(email: _emailA, password: _passwordA);
    await clientB.auth.signInWithPassword(email: _emailB, password: _passwordB);
    todosA = TodoRepositoryImpl(TodoRemoteDataSourceImpl(clientA));
    todosB = TodoRepositoryImpl(TodoRemoteDataSourceImpl(clientB));
  });

  tearDownAll(() async {
    if (!_configured) return;
    // Clean up anything a failed test left behind.
    for (final id in createdIds) {
      await todosA.deleteTodo(id);
    }
    await clientA.auth.signOut();
    await clientB.auth.signOut();
  });

  group('Authentication flow', () {
    test('wrong password gives a friendly AuthFailure', () async {
      final client = _newClient();
      final auth = AuthRepositoryImpl(AuthRemoteDataSourceImpl(client));

      final result = await auth.login(
        email: _emailA,
        password: 'definitely-wrong-password-1',
      );

      expect((result as Err).failure, isA<AuthFailure>());
    });

    test('correct password signs in and returns the user', () async {
      final client = _newClient();
      final auth = AuthRepositoryImpl(AuthRemoteDataSourceImpl(client));

      final user = _ok(await auth.login(email: _emailA, password: _passwordA));

      expect(user.email, _emailA.toLowerCase());
      await client.auth.signOut();
    });
  }, skip: skip);

  group('Todo CRUD as user A', () {
    late TodoEntity todo;

    test('create', () async {
      todo = _ok(
        await todosA.createTodo(
          TodoInput(
            title: 'Integration test task',
            category: TodoCategory.work,
            priority: TodoPriority.high,
            dueDate: DateTime.now().add(const Duration(days: 1)),
          ),
        ),
      );
      createdIds.add(todo.id);

      expect(todo.title, 'Integration test task');
      expect(
        todo.userId,
        clientA.auth.currentUser!.id,
        reason: 'user_id is filled in by the database from the JWT',
      );
    });

    test('read', () async {
      final todos = _ok(await todosA.getTodos());
      expect(todos.map((t) => t.id), contains(todo.id));
    });

    test('update', () async {
      final updated = _ok(
        await todosA.updateTodo(
          todo.id,
          const TodoInput(title: 'Updated title', category: TodoCategory.study),
        ),
      );
      expect(updated.title, 'Updated title');
      expect(updated.category, TodoCategory.study);
      expect(updated.updatedAt.isAfter(todo.updatedAt), isTrue);
    });

    test('complete', () async {
      final done = _ok(await todosA.setCompleted(todo.id, isCompleted: true));
      expect(done.isCompleted, isTrue);
    });

    test('database rejects an empty title (CHECK constraint)', () async {
      // Bypass the use-case validation to prove the database enforces it too.
      final result = await todosA.createTodo(const TodoInput(title: '   '));
      expect((result as Err).failure, isA<ValidationFailure>());
    });

    test('delete', () async {
      expect((await todosA.deleteTodo(todo.id)).isOk, isTrue);
      createdIds.remove(todo.id);
      expect((await todosA.getTodoById(todo.id)) is Err, isTrue);
    });
  }, skip: skip);

  group('User-specific data access (RLS)', () {
    late TodoEntity privateTodo;

    setUpAll(() async {
      if (!_configured) return;
      privateTodo = _ok(
        await todosA.createTodo(const TodoInput(title: "A's private task")),
      );
      createdIds.add(privateTodo.id);
    });

    test('user B cannot see user A\'s todos', () async {
      final todosOfB = _ok(await todosB.getTodos());
      expect(todosOfB.map((t) => t.id), isNot(contains(privateTodo.id)));

      final direct = await todosB.getTodoById(privateTodo.id);
      expect((direct as Err).failure, isA<NotFoundFailure>());
    });

    test('user B cannot update user A\'s todo', () async {
      final result = await todosB.updateTodo(
        privateTodo.id,
        const TodoInput(title: 'Hacked'),
      );
      expect(result is Err, isTrue);

      final stillMine = _ok(await todosA.getTodoById(privateTodo.id));
      expect(stillMine.title, "A's private task");
    });

    test('user B cannot delete user A\'s todo', () async {
      final result = await todosB.deleteTodo(privateTodo.id);
      expect((result as Err).failure, isA<NotFoundFailure>());
      expect((await todosA.getTodoById(privateTodo.id)).isOk, isTrue);
    });

    test('user B cannot insert a todo owned by user A', () async {
      final userA = clientA.auth.currentUser!.id;
      await expectLater(
        clientB.from('todos').insert({'title': 'Spoofed', 'user_id': userA}),
        throwsA(
          isA<PostgrestException>().having((e) => e.code, 'code', '42501'),
        ),
      );
    });

    test('anonymous clients cannot read todos', () async {
      final anon = _newClient();
      // The anon role has no privileges on the table: permission denied.
      await expectLater(
        anon.from('todos').select('id'),
        throwsA(
          isA<PostgrestException>().having((e) => e.code, 'code', '42501'),
        ),
      );
    });
  }, skip: skip);
}
