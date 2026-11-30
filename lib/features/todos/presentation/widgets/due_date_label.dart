import 'package:flutter/material.dart';

import '../../../../core/extensions/context_x.dart';
import '../../../../core/extensions/date_time_x.dart';
import '../../domain/entities/todo_entity.dart';

/// "Today, 5:00 PM", "Tomorrow", "Mon, Dec 8, 2026"; red when overdue.
class DueDateLabel extends StatelessWidget {
  const DueDateLabel({super.key, required this.todo, this.compact = true});

  final TodoEntity todo;
  final bool compact;

  static String describe(BuildContext context, TodoEntity todo) {
    final due = todo.dueDate;
    if (due == null) return 'No due date';
    final now = DateTime.now();
    final String day;
    if (due.isSameDay(now)) {
      day = 'Today';
    } else if (due.isSameDay(now.add(const Duration(days: 1)))) {
      day = 'Tomorrow';
    } else if (due.isSameDay(now.subtract(const Duration(days: 1)))) {
      day = 'Yesterday';
    } else {
      day = context.formatDate(due);
    }
    return todo.hasDueTime ? '$day, ${context.formatTime(due)}' : day;
  }

  @override
  Widget build(BuildContext context) {
    if (todo.dueDate == null) return const SizedBox.shrink();
    final overdue = todo.isOverdue(DateTime.now());
    final color = overdue
        ? context.colors.error
        : context.colors.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          overdue ? Icons.warning_amber_rounded : Icons.event_rounded,
          size: compact ? 13 : 18,
          color: color,
        ),
        const SizedBox(width: 4),
        Text(
          overdue && compact
              ? 'Overdue · ${describe(context, todo)}'
              : describe(context, todo),
          style:
              (compact
                      ? context.textTheme.labelSmall
                      : context.textTheme.bodyMedium)
                  ?.copyWith(
                    color: color,
                    fontWeight: overdue ? FontWeight.w600 : null,
                  ),
        ),
      ],
    );
  }
}
