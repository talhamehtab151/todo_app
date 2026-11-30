import 'package:equatable/equatable.dart';

import 'todo_entity.dart';
import 'todo_enums.dart';

/// Dashboard numbers, calculated from the user's todos.
class TodoStatistics extends Equatable {
  const TodoStatistics({
    required this.total,
    required this.completed,
    required this.pending,
    required this.overdue,
    required this.today,
    required this.upcoming,
    required this.countByCategory,
  });

  factory TodoStatistics.fromTodos(List<TodoEntity> todos, DateTime now) {
    final completed = todos.where((t) => t.isCompleted).length;
    int byDeadline(TodoEntity a, TodoEntity b) =>
        a.deadline!.compareTo(b.deadline!);

    return TodoStatistics(
      total: todos.length,
      completed: completed,
      pending: todos.length - completed,
      overdue: todos.where((t) => t.isOverdue(now)).length,
      today: todos.where((t) => t.isDueToday(now)).toList()..sort(byDeadline),
      upcoming: todos.where((t) => t.isUpcoming(now)).toList()
        ..sort(byDeadline),
      countByCategory: {
        for (final category in TodoCategory.values)
          category: todos.where((t) => t.category == category).length,
      },
    );
  }

  final int total;
  final int completed;
  final int pending;
  final int overdue;

  /// Tasks due today (completed or not), earliest first.
  final List<TodoEntity> today;

  /// Pending tasks due in the next 7 days (after today), earliest first.
  final List<TodoEntity> upcoming;
  final Map<TodoCategory, int> countByCategory;

  /// 0.0 – 1.0
  double get completionRate => total == 0 ? 0 : completed / total;

  int get completionPercent => (completionRate * 100).round();

  @override
  List<Object?> get props => [
    total,
    completed,
    pending,
    overdue,
    today,
    upcoming,
    countByCategory,
  ];
}
