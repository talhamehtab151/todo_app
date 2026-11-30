import 'package:flutter_test/flutter_test.dart';
import 'package:todo_app/features/todos/data/models/todo_model.dart';
import 'package:todo_app/features/todos/domain/entities/todo_enums.dart';
import 'package:todo_app/features/todos/domain/entities/todo_input.dart';

void main() {
  final json = <String, dynamic>{
    'id': 'abc',
    'user_id': 'user-1',
    'title': 'Write report',
    'description': 'Quarterly numbers',
    'category': 'work',
    'priority': 'high',
    'is_completed': false,
    'due_date': '2026-12-05T15:30:00+00:00',
    'has_due_time': true,
    'created_at': '2026-12-01T08:00:00+00:00',
    'updated_at': '2026-12-01T09:00:00+00:00',
  };

  group('TodoModel.fromJson', () {
    test('maps every column', () {
      final todo = TodoModel.fromJson(json);

      expect(todo.id, 'abc');
      expect(todo.userId, 'user-1');
      expect(todo.title, 'Write report');
      expect(todo.description, 'Quarterly numbers');
      expect(todo.category, TodoCategory.work);
      expect(todo.priority, TodoPriority.high);
      expect(todo.isCompleted, isFalse);
      expect(todo.hasDueTime, isTrue);
    });

    test('converts UTC timestamps to local time', () {
      final todo = TodoModel.fromJson(json);

      expect(todo.dueDate!.isUtc, isFalse);
      expect(todo.dueDate!.toUtc(), DateTime.utc(2026, 12, 5, 15, 30));
    });

    test('handles null optional fields and unknown enum values', () {
      final todo = TodoModel.fromJson({
        ...json,
        'description': null,
        'due_date': null,
        'category': 'something-new',
        'priority': null,
      });

      expect(todo.description, isNull);
      expect(todo.dueDate, isNull);
      expect(todo.category, TodoCategory.other);
      expect(todo.priority, TodoPriority.medium);
    });
  });

  group('TodoModel JSON round trip', () {
    test('toJson produces data that fromJson reads back identically', () {
      final original = TodoModel.fromJson(json);
      final copy = TodoModel.fromJson(original.toJson());

      expect(copy, original);
    });
  });

  group('TodoModel.inputToJson', () {
    test('uses database values, UTC dates and never sends user_id', () {
      final due = DateTime(2026, 12, 5, 10);
      final data = TodoModel.inputToJson(
        TodoInput(
          title: 'Gym',
          category: TodoCategory.health,
          priority: TodoPriority.low,
          dueDate: due,
          hasDueTime: true,
        ),
      );

      expect(data['title'], 'Gym');
      expect(data['category'], 'health');
      expect(data['priority'], 'low');
      expect(data['due_date'], due.toUtc().toIso8601String());
      expect(data['has_due_time'], isTrue);
      expect(data.containsKey('user_id'), isFalse);
    });

    test('has_due_time is false without a due date', () {
      final data = TodoModel.inputToJson(
        const TodoInput(title: 'x', hasDueTime: true),
      );
      expect(data['due_date'], isNull);
      expect(data['has_due_time'], isFalse);
    });
  });
}
