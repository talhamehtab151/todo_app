import 'package:todo_app/features/todos/domain/entities/todo_entity.dart';
import 'package:todo_app/features/todos/domain/entities/todo_enums.dart';

/// A fixed "now" so date-based tests never depend on the real clock.
final DateTime testNow = DateTime(2026, 12, 1, 12);

TodoEntity buildTodo({
  String id = 'todo-1',
  String title = 'Buy milk',
  String? description,
  TodoCategory category = TodoCategory.personal,
  TodoPriority priority = TodoPriority.medium,
  bool isCompleted = false,
  DateTime? dueDate,
  bool hasDueTime = false,
  DateTime? createdAt,
}) {
  final created = createdAt ?? DateTime(2026, 11, 30, 9);
  return TodoEntity(
    id: id,
    userId: 'user-1',
    title: title,
    description: description,
    category: category,
    priority: priority,
    isCompleted: isCompleted,
    dueDate: dueDate,
    hasDueTime: hasDueTime,
    createdAt: created,
    updatedAt: created,
  );
}
