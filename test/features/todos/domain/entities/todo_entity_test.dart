import 'package:flutter_test/flutter_test.dart';
import 'package:todo_app/features/todos/domain/entities/todo_enums.dart';
import 'package:todo_app/features/todos/domain/entities/todo_input.dart';
import 'package:todo_app/features/todos/domain/entities/todo_statistics.dart';

import '../../../../helpers/fixtures.dart';

void main() {
  group('TodoEntity.isOverdue', () {
    test('is false without a due date', () {
      expect(buildTodo().isOverdue(testNow), isFalse);
    });

    test('date-only task is not overdue until the due day has ended', () {
      final dueToday = buildTodo(dueDate: DateTime(2026, 12, 1));
      final dueYesterday = buildTodo(dueDate: DateTime(2026, 11, 30));

      expect(dueToday.isOverdue(testNow), isFalse);
      expect(dueYesterday.isOverdue(testNow), isTrue);
    });

    test('task with a time is overdue right after that time', () {
      final dueAt11 = buildTodo(
        dueDate: DateTime(2026, 12, 1, 11),
        hasDueTime: true,
      );
      expect(dueAt11.isOverdue(testNow), isTrue);
    });

    test('completed tasks are never overdue', () {
      final done = buildTodo(dueDate: DateTime(2026, 11, 1), isCompleted: true);
      expect(done.isOverdue(testNow), isFalse);
    });
  });

  group('TodoEntity due helpers', () {
    test('isDueToday compares the calendar day', () {
      expect(
        buildTodo(dueDate: DateTime(2026, 12, 1, 23, 59)).isDueToday(testNow),
        isTrue,
      );
      expect(
        buildTodo(dueDate: DateTime(2026, 12, 2)).isDueToday(testNow),
        isFalse,
      );
    });

    test('isUpcoming covers the next 7 days after today, pending only', () {
      expect(
        buildTodo(dueDate: DateTime(2026, 12, 2)).isUpcoming(testNow),
        isTrue,
      );
      expect(
        buildTodo(dueDate: DateTime(2026, 12, 8)).isUpcoming(testNow),
        isTrue,
      );
      expect(
        buildTodo(dueDate: DateTime(2026, 12, 9)).isUpcoming(testNow),
        isFalse,
      );
      expect(
        buildTodo(dueDate: DateTime(2026, 12, 1)).isUpcoming(testNow),
        isFalse,
        reason: 'today is not "upcoming"',
      );
      expect(
        buildTodo(
          dueDate: DateTime(2026, 12, 3),
          isCompleted: true,
        ).isUpcoming(testNow),
        isFalse,
      );
    });
  });

  group('TodoEntity.copyWith', () {
    test('changes only the given fields', () {
      final todo = buildTodo(description: 'old');
      final updated = todo.copyWith(isCompleted: true, title: 'New');

      expect(updated.isCompleted, isTrue);
      expect(updated.title, 'New');
      expect(updated.description, 'old');
      expect(updated.id, todo.id);
    });

    test('clearDueDate removes the date and the time flag', () {
      final todo = buildTodo(dueDate: DateTime(2026, 12, 3), hasDueTime: true);
      final cleared = todo.copyWith(clearDueDate: true);

      expect(cleared.dueDate, isNull);
      expect(cleared.hasDueTime, isFalse);
    });
  });

  group('TodoInput', () {
    test('normalized trims text and drops an empty description', () {
      const input = TodoInput(title: '  Read  ', description: '   ');
      final normalized = input.normalized();

      expect(normalized.title, 'Read');
      expect(normalized.description, isNull);
    });

    test('hasDueTime is false when there is no due date', () {
      const input = TodoInput(title: 'x', hasDueTime: true);
      expect(input.normalized().hasDueTime, isFalse);
    });

    test('validate rejects empty and too-long titles', () {
      expect(const TodoInput(title: '   ').validate(), isNotNull);
      expect(TodoInput(title: 'a' * 201).validate(), isNotNull);
      expect(const TodoInput(title: 'Valid').validate(), isNull);
    });
  });

  group('TodoStatistics', () {
    test('counts totals, overdue, today and upcoming', () {
      final todos = [
        buildTodo(id: '1', isCompleted: true),
        buildTodo(id: '2', dueDate: DateTime(2026, 11, 29)), // overdue
        buildTodo(
          id: '3',
          dueDate: DateTime(2026, 12, 1, 18),
          hasDueTime: true,
        ),
        buildTodo(id: '4', dueDate: DateTime(2026, 12, 4)), // upcoming
        buildTodo(id: '5', category: TodoCategory.work),
      ];

      final stats = TodoStatistics.fromTodos(todos, testNow);

      expect(stats.total, 5);
      expect(stats.completed, 1);
      expect(stats.pending, 4);
      expect(stats.overdue, 1);
      expect(stats.today.map((t) => t.id), ['3']);
      expect(stats.upcoming.map((t) => t.id), ['4']);
      expect(stats.completionPercent, 20);
      expect(stats.countByCategory[TodoCategory.work], 1);
    });

    test('completion rate is 0 when there are no tasks', () {
      final stats = TodoStatistics.fromTodos(const [], testNow);
      expect(stats.completionRate, 0);
    });
  });
}
